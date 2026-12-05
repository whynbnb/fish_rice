import 'dart:math' as math;

import '../models/model_spec.dart';
import '../models/planner_config.dart';

/// 单个模型在当前规划参数下的用量结果。
class ModelUsage {
  final ModelSpec model;
  final double share;
  final double spend;

  /// API 调用次数。按任务模式下，等于任务数 × 每任务轮次。
  final double requests;

  /// 任务数。按请求模式下等于请求数。
  final double tasks;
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
  final double compactionCost;
  final bool longContext;

  const ModelUsage({
    required this.model,
    required this.share,
    required this.spend,
    required this.requests,
    required this.tasks,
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
    this.compactionCost = 0,
    this.longContext = false,
  });
}

class PlanResult {
  final List<ModelUsage> usages;
  final List<ModelSpec> freeModels;
  final double budget;
  final double totalTokens;
  final double totalInput;
  final double totalCached;
  final double totalOutput;
  final double totalRequests;
  final double totalTasks;
  final double totalSpend;
  final double compactionCost;
  final int days;
  final double dailyTokens;
  final double dailyTasks;
  final double blendedUnitCost;
  final double blendedMultiplier;
  final double cacheSavings;
  final CalcMode mode;
  final int turnsPerTask;

  const PlanResult({
    required this.usages,
    this.freeModels = const [],
    required this.budget,
    required this.totalTokens,
    required this.totalInput,
    required this.totalCached,
    required this.totalOutput,
    required this.totalRequests,
    required this.totalTasks,
    required this.totalSpend,
    required this.compactionCost,
    required this.days,
    required this.dailyTokens,
    required this.dailyTasks,
    required this.blendedUnitCost,
    required this.blendedMultiplier,
    required this.cacheSavings,
    required this.mode,
    required this.turnsPerTask,
  });

  bool get isEmpty => totalTokens <= 0 && freeModels.isEmpty;

  double get cacheHitRate => totalInput <= 0 ? 0 : totalCached / totalInput;

  /// 每个模型平均每条请求的 token 数（用于展示）。
  double get tokensPerRequest =>
      totalRequests <= 0 ? 0 : totalTokens / totalRequests;

  /// 每个任务平均消耗的 token 数。
  double get tokensPerTask => totalTasks <= 0 ? 0 : totalTokens / totalTasks;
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

/// 当前口径下可能出现的最大单轮上下文，用于判断长上下文档位。
double maxContextTokens(PlannerConfig config) {
  final initial = math.max(1.0, config.inputPerRequest);
  if (config.calcMode == CalcMode.perRequest) return initial;
  final turns = math.max(1, config.turnsPerTask);
  final growth = math.max(0.0, config.contextGrowthPerTurn);
  final plainMax = initial + growth * (turns - 1);
  if (!config.compactionEnabled) return plainMax;
  final compactTurn = config.compactionTurn.clamp(1, turns);
  final before = initial + growth * (compactTurn - 1);
  final compacted = math.max(1.0, config.compactedContextTokens);
  final after = compacted + growth * (turns - compactTurn);
  return math.max(math.max(before, after), initial);
}

/// 当前口径下，模型实际使用的价目表（含长上下文档位）。
TokenPricing resolvedPricing(ModelSpec model, PlannerConfig config) =>
    model.pricingFor(config.currency, inputTokens: maxContextTokens(config));

/// 当前口径是否触发模型的长上下文档位。
bool usesLongContextPricing(ModelSpec model, PlannerConfig config) =>
    model.usesLongContext(maxContextTokens(config));

/// 按任务模式下，一个任务累计发送的输入 token 数（不含缓存折算）。
double sessionInputTokens(PlannerConfig config) {
  if (config.calcMode != CalcMode.perTask) {
    return math.max(1.0, config.inputPerRequest);
  }
  final count = math.max(1, config.turnsPerTask);
  final growth = math.max(0.0, config.contextGrowthPerTurn);
  final compactTurn = config.compactionTurn.clamp(1, count);
  var context = math.max(1.0, config.inputPerRequest);
  var total = 0.0;
  for (var turn = 1; turn <= count; turn++) {
    if (config.compactionEnabled && turn == compactTurn) {
      context = math.max(1.0, config.compactedContextTokens);
    }
    total += context;
    context += growth;
  }
  return total;
}

/// 某一轮的缓存命中率。启用逐轮曲线且按任务计算时，首轮低、之后爬升到稳定值。
double cacheRateForTurn(PlannerConfig config, int turn) {
  final fallback = config.cacheHitRate.clamp(0.0, 1.0);
  if (!config.cacheCurveEnabled || config.calcMode != CalcMode.perTask) {
    return fallback;
  }
  final first = config.firstTurnCacheHitRate.clamp(0.0, 1.0);
  final steady = config.steadyCacheHitRate.clamp(0.0, 1.0);
  if (turn <= 1) return first;
  final ramp = config.cacheRampTurns.clamp(1, 1000);
  if (ramp <= 1 || turn >= ramp) return steady;
  final progress = (turn - 1) / (ramp - 1);
  return first + (steady - first) * progress;
}

/// 单轮成本明细，用于逐轮曲线展示。
class TaskTurnPoint {
  final int turn;
  final double contextTokens;
  final double cacheHitRate;
  final double cost;
  final bool longContext;

  const TaskTurnPoint({
    required this.turn,
    required this.contextTokens,
    required this.cacheHitRate,
    required this.cost,
    required this.longContext,
  });
}

class _TurnCost {
  final int turn;
  final double context;
  final double cacheRate;
  final double cacheCost;
  final double cacheWriteCost;
  final double missCost;
  final double outputCost;
  final double compactionCost;
  final double cacheSavings;
  final bool longContext;

  const _TurnCost({
    required this.turn,
    required this.context,
    required this.cacheRate,
    required this.cacheCost,
    required this.cacheWriteCost,
    required this.missCost,
    required this.outputCost,
    required this.compactionCost,
    required this.cacheSavings,
    required this.longContext,
  });

  double get cost =>
      cacheCost + cacheWriteCost + missCost + outputCost + compactionCost;
}

_TurnCost _turnCost(
  ModelSpec model,
  PlannerConfig config,
  int turn,
  double context, {
  double compactionCost = 0,
  int? cacheTurn,
}) {
  final scale = priceScale(model, config);
  final pricing = model.pricingFor(config.currency, inputTokens: context);
  final cacheRate = cacheRateForTurn(config, cacheTurn ?? turn);
  final writeShare = config.cacheWriteShare.clamp(0.0, 1.0);
  final extended = config.cacheTtl == CacheTtl.extended;
  final cached = context * cacheRate;
  final uncached = context - cached;
  final writeTokens = uncached * writeShare;
  final missTokens = uncached - writeTokens;
  final cachePrice = pricing.cacheInput * scale;
  final writePrice = pricing.writePrice(extended: extended) * scale;
  final inputPrice = pricing.input * scale;
  final outputPrice = pricing.output * scale;
  final outputTokens =
      math.max(0.0, config.outputPerRequest) +
      math.max(0.0, config.reasoningTokensPerTurn);
  // 与「完全不使用缓存」相比的净节省：
  // 命中部分省下 cache input 差价，写入部分相对 miss 可能更贵也可能更便宜。
  final cacheSavings =
      (cached * (inputPrice - cachePrice) +
          writeTokens * (inputPrice - writePrice)) /
      1e6;
  return _TurnCost(
    turn: turn,
    context: context,
    cacheRate: cacheRate,
    cacheCost: cached * cachePrice / 1e6,
    cacheWriteCost: writeTokens * writePrice / 1e6,
    missCost: missTokens * inputPrice / 1e6,
    outputCost: outputTokens * outputPrice / 1e6,
    compactionCost: compactionCost,
    cacheSavings: cacheSavings,
    longContext: model.usesLongContext(context),
  );
}

double _compactionCost(ModelSpec model, PlannerConfig config, double context) {
  final scale = priceScale(model, config);
  final pricing = model.pricingFor(config.currency, inputTokens: context);
  final summary = math.max(1.0, config.compactedContextTokens);
  return (context * pricing.input + summary * pricing.output) * scale / 1e6;
}

List<_TurnCost> _turnCosts(ModelSpec model, PlannerConfig config) {
  if (config.calcMode != CalcMode.perTask) {
    return [_turnCost(model, config, 1, math.max(1.0, config.inputPerRequest))];
  }
  final count = math.max(1, config.turnsPerTask);
  final growth = math.max(0.0, config.contextGrowthPerTurn);
  final compactTurn = config.compactionTurn.clamp(1, count);
  final turns = <_TurnCost>[];
  var context = math.max(1.0, config.inputPerRequest);
  var cacheTurn = 1;
  for (var turn = 1; turn <= count; turn++) {
    var compaction = 0.0;
    if (config.compactionEnabled && turn == compactTurn) {
      compaction = _compactionCost(model, config, context);
      context = math.max(1.0, config.compactedContextTokens);
      // 压缩后上下文前缀已经改变，缓存曲线需要从首轮重新爬升。
      cacheTurn = 1;
    }
    turns.add(
      _turnCost(
        model,
        config,
        turn,
        context,
        compactionCost: compaction,
        cacheTurn: cacheTurn,
      ),
    );
    cacheTurn++;
    context += growth;
  }
  return turns;
}

class _UnitProfile {
  final double cost;
  final double inputTokens;
  final double outputTokens;
  final double cachedTokens;
  final double cacheCost;
  final double cacheWriteCost;
  final double missCost;
  final double outputCost;
  final double compactionCost;
  final double cacheSavings;
  final double turns;
  final bool longContext;

  const _UnitProfile({
    required this.cost,
    required this.inputTokens,
    required this.outputTokens,
    required this.cachedTokens,
    required this.cacheCost,
    required this.cacheWriteCost,
    required this.missCost,
    required this.outputCost,
    required this.compactionCost,
    required this.cacheSavings,
    required this.turns,
    required this.longContext,
  });

  double get totalTokens => inputTokens + outputTokens;

  double get unitCostPerMillion =>
      totalTokens <= 0 ? 0 : cost / totalTokens * 1e6;
}

/// 计算一个「单位」（一条请求或一个任务）的成本与 token 构成。
_UnitProfile _profileFor(ModelSpec model, PlannerConfig config) {
  final turns = _turnCosts(model, config);
  final outputPerTurn =
      math.max(0.0, config.outputPerRequest) +
      math.max(0.0, config.reasoningTokensPerTurn);
  double sum(double Function(_TurnCost) selector) =>
      turns.fold<double>(0, (value, turn) => value + selector(turn));

  return _UnitProfile(
    cost: sum((turn) => turn.cost),
    inputTokens: sum((turn) => turn.context),
    outputTokens: outputPerTurn * turns.length,
    cachedTokens: sum((turn) => turn.context * turn.cacheRate),
    cacheCost: sum((turn) => turn.cacheCost),
    cacheWriteCost: sum((turn) => turn.cacheWriteCost),
    missCost: sum((turn) => turn.missCost),
    outputCost: sum((turn) => turn.outputCost),
    compactionCost: sum((turn) => turn.compactionCost),
    cacheSavings: sum((turn) => turn.cacheSavings),
    turns: turns.length.toDouble(),
    longContext: turns.any((turn) => turn.longContext),
  );
}

/// 按任务模式下每一轮的成本与缓存命中率，用于逐轮曲线。
List<TaskTurnPoint> taskTurnBreakdown(ModelSpec model, PlannerConfig config) {
  if (config.calcMode != CalcMode.perTask) return const [];
  return [
    for (final turn in _turnCosts(model, config))
      TaskTurnPoint(
        turn: turn.turn,
        contextTokens: turn.context,
        cacheHitRate: turn.cacheRate,
        cost: turn.cost,
        longContext: turn.longContext,
      ),
  ];
}

/// 有效单价：一个单位的总成本折算到每百万 token。
double effectiveUnitCost(ModelSpec model, PlannerConfig config) {
  final profile = _profileFor(model, config);
  return profile.unitCostPerMillion;
}

/// 一个「单位」（一条请求或一个任务）的成本、token 与轮次。
class UnitEstimate {
  final double cost;
  final double tokens;
  final double turns;
  final double inputTokens;
  final double outputTokens;
  final double cachedTokens;
  final double cacheHitRate;

  const UnitEstimate({
    required this.cost,
    required this.tokens,
    required this.turns,
    this.inputTokens = 0,
    this.outputTokens = 0,
    this.cachedTokens = 0,
    this.cacheHitRate = 0,
  });

  bool get isValid => tokens > 0;
}

UnitEstimate estimateUnit(ModelSpec model, PlannerConfig config) {
  final profile = _profileFor(model, config);
  return UnitEstimate(
    cost: profile.cost,
    tokens: profile.totalTokens,
    turns: profile.turns,
    inputTokens: profile.inputTokens,
    outputTokens: profile.outputTokens,
    cachedTokens: profile.cachedTokens,
    cacheHitRate: profile.inputTokens <= 0
        ? 0
        : profile.cachedTokens / profile.inputTokens,
  );
}

/// 给定目标 token 或目标请求 / 任务后的成本估算。
class UsageCostEstimate {
  final double cost;
  final double tokens;
  final double units;
  final double requests;

  const UsageCostEstimate({
    required this.cost,
    required this.tokens,
    required this.units,
    required this.requests,
  });

  bool get isValid => tokens > 0;
}

UsageCostEstimate estimateUsageCost({
  required ModelSpec model,
  required PlannerConfig config,
  double? targetTokens,
  double? targetUnits,
}) {
  final estimate = estimateUnit(model, config);
  final units = targetTokens != null
      ? (estimate.tokens > 0 ? targetTokens / estimate.tokens : 0.0)
      : (targetUnits ?? 0.0);
  return UsageCostEstimate(
    cost: estimate.cost * units,
    tokens: estimate.tokens * units,
    units: units,
    requests: estimate.turns * units,
  );
}

PlanResult computePlan({
  required PlannerConfig config,
  required List<ModelSpec> models,
  List<ModelSpec>? allModels,
}) {
  final byId = {for (final model in models) model.id: model};
  // 基准倍率始终使用完整模型库中的 DeepSeek Flash，避免隐藏基准模型后
  // 回退到“第一个可见模型”，导致所有 × DS 倍率漂移。
  final lookup = {for (final model in (allModels ?? models)) model.id: model};
  final entries = <MixEntry>[
    for (final entry in config.mix)
      if (entry.weight > 0 && byId.containsKey(entry.modelId)) entry,
  ];
  final totalWeight = entries.fold<double>(0, (sum, e) => sum + e.weight);
  final budget = math.max(0.0, config.budget);

  final base =
      lookup[kBaseModelId] ?? (models.isNotEmpty ? models.first : null);
  final baseUnit = base == null ? 0.0 : effectiveUnitCost(base, config);

  final shares = <String, double>{};
  final unitCosts = <String, double>{};
  final profiles = <String, _UnitProfile>{};
  final freeModels = <ModelSpec>[];
  final seenFree = <String>{};
  var weightedUnit = 0.0;

  for (final entry in entries) {
    final model = byId[entry.modelId]!;
    final share = totalWeight <= 0 ? 0.0 : entry.weight / totalWeight;
    final profile = _profileFor(model, config);
    final unitCost = profile.unitCostPerMillion;
    shares[model.id] = share;
    unitCosts[model.id] = unitCost;
    profiles[model.id] = profile;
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
    final profile = profiles[model.id]!;
    final tokensPerUnit = profile.totalTokens;
    if (unitCost <= 0 || tokensPerUnit <= 0) {
      if (unitCost <= 0 && tokensPerUnit > 0 && seenFree.add(model.id)) {
        freeModels.add(model);
      }
      continue;
    }

    final tokens = config.mixMode == MixMode.budgetShare
        ? (budget * share) / unitCost * 1e6
        : usageTotalTokens * share;
    final units = tokens / tokensPerUnit;
    final inputTokens = tokens * (profile.inputTokens / tokensPerUnit);
    final cachedTokens = tokens * (profile.cachedTokens / tokensPerUnit);
    final outputTokens = tokens * (profile.outputTokens / tokensPerUnit);

    usages.add(
      ModelUsage(
        model: model,
        share: share,
        spend: profile.cost * units,
        requests: units * profile.turns,
        tasks: units,
        inputTokens: inputTokens,
        cachedInputTokens: cachedTokens,
        uncachedInputTokens: inputTokens - cachedTokens,
        outputTokens: outputTokens,
        totalTokens: tokens,
        unitCostPerMillion: unitCost,
        multiplier: baseUnit > 0 ? unitCost / baseUnit : 1,
        cacheCost: profile.cacheCost * units,
        cacheWriteCost: profile.cacheWriteCost * units,
        missCost: profile.missCost * units,
        outputCost: profile.outputCost * units,
        compactionCost: profile.compactionCost * units,
        longContext: profile.longContext,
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
  final totalTasks = sum((u) => u.tasks);
  final totalSpend = sum((u) => u.spend);
  final compactionCost = sum((u) => u.compactionCost);
  final days = config.periodDays <= 0 ? 1 : config.periodDays;

  final cacheSavings = <double>[
    for (final usage in usages)
      profiles[usage.model.id]!.cacheSavings * usage.tasks,
  ].fold<double>(0, (a, b) => a + b);

  return PlanResult(
    usages: usages,
    freeModels: freeModels,
    budget: budget,
    totalTokens: totalTokens,
    totalInput: totalInput,
    totalCached: totalCached,
    totalOutput: totalOutput,
    totalRequests: totalRequests,
    totalTasks: totalTasks,
    totalSpend: totalSpend,
    compactionCost: compactionCost,
    days: days,
    dailyTokens: totalTokens / days,
    dailyTasks: totalTasks / days,
    blendedUnitCost: totalTokens > 0 ? totalSpend / totalTokens * 1e6 : 0,
    blendedMultiplier: totalTokens > 0
        ? sum((u) => u.multiplier * u.totalTokens) / totalTokens
        : 0,
    cacheSavings: cacheSavings,
    mode: config.calcMode,
    turnsPerTask: config.calcMode == CalcMode.perTask
        ? math.max(1, config.turnsPerTask)
        : 1,
  );
}

/// 缓存率上下波动时的可用 token 区间。
class TokenRange {
  final double low;
  final double mid;
  final double high;
  final double delta;

  const TokenRange({
    required this.low,
    required this.mid,
    required this.high,
    required this.delta,
  });
}

TokenRange tokenRange({
  required PlannerConfig config,
  required List<ModelSpec> models,
  List<ModelSpec>? allModels,
  double delta = 0.1,
}) {
  final safeDelta = delta.abs().clamp(0.0, 1.0);
  double tokensAt(double offset) {
    final next = config.copyWith(
      cacheHitRate: (config.cacheHitRate + offset).clamp(0.0, 1.0),
      firstTurnCacheHitRate: (config.firstTurnCacheHitRate + offset).clamp(
        0.0,
        1.0,
      ),
      steadyCacheHitRate: (config.steadyCacheHitRate + offset).clamp(0.0, 1.0),
    );
    return computePlan(
      config: next,
      models: models,
      allModels: allModels,
    ).totalTokens;
  }

  final low = tokensAt(-safeDelta);
  final high = tokensAt(safeDelta);
  return TokenRange(
    low: math.min(low, high),
    mid: tokensAt(0),
    high: math.max(low, high),
    delta: safeDelta,
  );
}
