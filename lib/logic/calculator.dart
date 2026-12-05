import 'dart:math' as math;

import '../models/model_spec.dart';
import '../models/planner_config.dart';

/// 单个模型在当前规划参数下的用量结果。
class ModelUsage {
  final ModelSpec model;
  final double share;
  final double spend;
  final double requests;
  final double inputTokens;
  final double cachedInputTokens;
  final double uncachedInputTokens;
  final double outputTokens;
  final double totalTokens;
  final double unitCostPerMillion;
  final double multiplier;
  final double cacheCost;
  final double cacheWriteCost;
  final double missCost;
  final double outputCost;
  final bool longContext;

  const ModelUsage({
    required this.model,
    required this.share,
    required this.spend,
    required this.requests,
    required this.inputTokens,
    required this.cachedInputTokens,
    required this.uncachedInputTokens,
    required this.outputTokens,
    required this.totalTokens,
    required this.unitCostPerMillion,
    required this.multiplier,
    required this.cacheCost,
    required this.cacheWriteCost,
    required this.missCost,
    required this.outputCost,
    this.longContext = false,
  });
}

class PlanResult {
  final List<ModelUsage> usages;
  final double budget;
  final double totalTokens;
  final double totalInput;
  final double totalCached;
  final double totalOutput;
  final double totalRequests;
  final double totalSpend;
  final int days;
  final double dailyTokens;
  final double blendedUnitCost;
  final double blendedMultiplier;
  final double cacheSavings;

  const PlanResult({
    required this.usages,
    required this.budget,
    required this.totalTokens,
    required this.totalInput,
    required this.totalCached,
    required this.totalOutput,
    required this.totalRequests,
    required this.totalSpend,
    required this.days,
    required this.dailyTokens,
    required this.blendedUnitCost,
    required this.blendedMultiplier,
    required this.cacheSavings,
  });

  bool get isEmpty => usages.isEmpty || totalTokens <= 0;

  double get cacheHitRate => totalInput <= 0 ? 0 : totalCached / totalInput;

  /// 每个模型平均每条请求的 token 数（用于展示）。
  double get tokensPerRequest =>
      totalRequests <= 0 ? 0 : totalTokens / totalRequests;
}

/// 价格系数：峰谷时段加权后，再应用模型倍率。
double priceScale(ModelSpec model, PlannerConfig config) {
  final peak = config.peakShare.clamp(0.0, 1.0);
  final offPeak = config.offPeakShare.clamp(0.0, 1.0 - peak);
  final mid = (1 - peak - offPeak).clamp(0.0, 1.0);
  final timeFactor =
      peak * model.peakMultiplier + offPeak * model.offPeakMultiplier + mid;
  return timeFactor * model.priceMultiplier;
}

double _requestInput(PlannerConfig config) =>
    math.max(1.0, config.inputPerRequest);

/// 当前请求大小下，模型实际使用的价目表（含长上下文档位）。
TokenPricing resolvedPricing(ModelSpec model, PlannerConfig config) =>
    model.pricingFor(config.currency, inputTokens: _requestInput(config));

/// 当前请求是否触发模型的长上下文档位。
bool usesLongContextPricing(ModelSpec model, PlannerConfig config) =>
    model.usesLongContext(_requestInput(config));

/// 有效输入单价（把缓存命中率折算进去），单位：币种 / 百万 token。
double effectiveInputUnit(ModelSpec model, PlannerConfig config) {
  final pricing = resolvedPricing(model, config);
  final scale = priceScale(model, config);
  final cachePrice = pricing.cacheInput * scale;
  final cacheWritePrice =
      pricing.writePrice(extended: config.cacheTtl == CacheTtl.extended) *
      scale;
  final inputPrice = pricing.input * scale;
  final writeShare = config.cacheWriteShare.clamp(0.0, 1.0);
  final missUnit = (1 - writeShare) * inputPrice + writeShare * cacheWritePrice;
  return config.cacheHitRate * cachePrice +
      (1 - config.cacheHitRate) * missUnit;
}

/// 混合单价：按典型输入/输出比例折算，单位：币种 / 百万 token。
double effectiveUnitCost(ModelSpec model, PlannerConfig config) {
  final input = math.max(1.0, config.inputPerRequest);
  final output = math.max(0.0, config.outputPerRequest);
  final total = input + output;
  final pricing = resolvedPricing(model, config);
  final outputPrice = pricing.output * priceScale(model, config);
  return (input * effectiveInputUnit(model, config) + output * outputPrice) /
      total;
}

PlanResult computePlan({
  required PlannerConfig config,
  required List<ModelSpec> models,
}) {
  final byId = {for (final model in models) model.id: model};
  final entries = <MixEntry>[
    for (final entry in config.mix)
      if (entry.weight > 0 && byId.containsKey(entry.modelId)) entry,
  ];
  final totalWeight = entries.fold<double>(0, (sum, e) => sum + e.weight);
  final budget = math.max(0.0, config.budget);
  final inputPerRequest = math.max(1.0, config.inputPerRequest);
  final outputPerRequest = math.max(0.0, config.outputPerRequest);
  final perRequest = inputPerRequest + outputPerRequest;
  final cacheRate = config.cacheHitRate.clamp(0.0, 1.0);

  final base = byId[kBaseModelId] ?? (models.isNotEmpty ? models.first : null);
  final baseUnit = base == null ? 0.0 : effectiveUnitCost(base, config);

  final shares = <String, double>{};
  final unitCosts = <String, double>{};
  var weightedUnit = 0.0;

  for (final entry in entries) {
    final model = byId[entry.modelId]!;
    final share = totalWeight <= 0 ? 0.0 : entry.weight / totalWeight;
    final unitCost = effectiveUnitCost(model, config);
    shares[model.id] = share;
    unitCosts[model.id] = unitCost;
    weightedUnit += share * unitCost;
  }

  final usageTotalTokens = weightedUnit > 0 && budget > 0
      ? budget / weightedUnit * 1e6
      : 0.0;

  final usages = <ModelUsage>[];
  for (final entry in entries) {
    final model = byId[entry.modelId]!;
    final share = shares[model.id]!;
    final unitCost = unitCosts[model.id]!;
    if (unitCost <= 0) continue;

    final tokens = config.mixMode == MixMode.budgetShare
        ? (budget * share) / unitCost * 1e6
        : usageTotalTokens * share;

    final requests = tokens / perRequest;
    final inputTokens = tokens * (inputPerRequest / perRequest);
    final cachedTokens = inputTokens * cacheRate;
    final outputTokens = tokens * (outputPerRequest / perRequest);
    final pricing = resolvedPricing(model, config);
    final scale = priceScale(model, config);
    final cachePrice = pricing.cacheInput * scale;
    final cacheWritePrice =
        pricing.writePrice(extended: config.cacheTtl == CacheTtl.extended) *
        scale;
    final inputPrice = pricing.input * scale;
    final outputPrice = pricing.output * scale;
    final writeShare = config.cacheWriteShare.clamp(0.0, 1.0);

    final cacheCost = cachedTokens * cachePrice / 1e6;
    final writeTokens = (inputTokens - cachedTokens) * writeShare;
    final cacheWriteCost = writeTokens * cacheWritePrice / 1e6;
    final missCost =
        (inputTokens - cachedTokens - writeTokens) * inputPrice / 1e6;
    final outputCost = outputTokens * outputPrice / 1e6;

    usages.add(
      ModelUsage(
        model: model,
        share: share,
        spend: cacheCost + cacheWriteCost + missCost + outputCost,
        requests: requests,
        inputTokens: inputTokens,
        cachedInputTokens: cachedTokens,
        uncachedInputTokens: inputTokens - cachedTokens,
        outputTokens: outputTokens,
        totalTokens: tokens,
        unitCostPerMillion: unitCost,
        multiplier: baseUnit > 0 ? unitCost / baseUnit : 1,
        cacheCost: cacheCost,
        cacheWriteCost: cacheWriteCost,
        missCost: missCost,
        outputCost: outputCost,
        longContext: usesLongContextPricing(model, config),
      ),
    );
  }

  double sum(double Function(ModelUsage) selector) =>
      usages.fold<double>(0, (value, usage) => value + selector(usage));

  final totalTokens = sum((u) => u.totalTokens);
  final totalInput = sum((u) => u.inputTokens);
  final totalCached = sum((u) => u.cachedInputTokens);
  final totalOutput = sum((u) => u.outputTokens);
  final totalRequests = sum((u) => u.requests);
  final totalSpend = sum((u) => u.spend);
  final days = config.periodDays <= 0 ? 1 : config.periodDays;

  final cacheSavings = <double>[
    for (final usage in usages)
      usage.cachedInputTokens *
          (resolvedPricing(usage.model, config).input -
              resolvedPricing(usage.model, config).cacheInput) *
          priceScale(usage.model, config) /
          1e6,
  ].fold<double>(0, (a, b) => a + b);

  return PlanResult(
    usages: usages,
    budget: budget,
    totalTokens: totalTokens,
    totalInput: totalInput,
    totalCached: totalCached,
    totalOutput: totalOutput,
    totalRequests: totalRequests,
    totalSpend: totalSpend,
    days: days,
    dailyTokens: totalTokens / days,
    blendedUnitCost: totalTokens > 0 ? totalSpend / totalTokens * 1e6 : 0,
    blendedMultiplier: totalTokens > 0
        ? sum((u) => u.multiplier * u.totalTokens) / totalTokens
        : 0,
    cacheSavings: cacheSavings,
  );
}
