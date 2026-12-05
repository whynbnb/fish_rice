import '../models/model_spec.dart';
import '../models/planner_config.dart';
import 'calculator.dart';

/// 缓存率扫描点：给定缓存命中率下的可用 token 与混合单价。
class CacheSensitivityPoint {
  final double rate;
  final double tokens;
  final double unitCost;

  const CacheSensitivityPoint({
    required this.rate,
    required this.tokens,
    required this.unitCost,
  });
}

/// 输入长度扫描点：给定单次输入下的混合单价与是否进入长上下文档位。
class ContextSensitivityPoint {
  final double inputTokens;
  final double unitCost;
  final bool longContext;

  const ContextSensitivityPoint({
    required this.inputTokens,
    required this.unitCost,
    required this.longContext,
  });
}

/// 扫描缓存命中率对可用 token 的影响。
List<CacheSensitivityPoint> cacheSensitivity({
  required ModelSpec model,
  required PlannerConfig config,
  double? budget,
  List<double>? rates,
}) {
  final effectiveBudget = budget ?? (config.budget > 0 ? config.budget : 10);
  final samples = rates ?? const [0, 0.25, 0.5, 0.75, 0.9, 0.95, 0.99, 1.0];
  return [
    for (final rate in samples)
      _cachePoint(model, config, effectiveBudget, rate),
  ];
}

CacheSensitivityPoint _cachePoint(
  ModelSpec model,
  PlannerConfig config,
  double budget,
  double rate,
) {
  final next = config.copyWith(
    budget: budget,
    cacheHitRate: rate.clamp(0.0, 1.0),
    // 逐轮缓存曲线开启时固定 cacheHitRate 不会参与计算，
    // 这里扫描的是固定命中率，因此需要显式关闭曲线。
    cacheCurveEnabled: false,
    mix: [MixEntry(modelId: model.id, weight: 1)],
  );
  final plan = computePlan(config: next, models: [model]);
  return CacheSensitivityPoint(
    rate: rate,
    tokens: plan.totalTokens,
    unitCost: plan.blendedUnitCost,
  );
}

/// 扫描单次输入长度对混合单价的影响，用于观察长上下文阶梯跳变。
List<ContextSensitivityPoint> contextSensitivity({
  required ModelSpec model,
  required PlannerConfig config,
  List<double>? inputs,
}) {
  final samples =
      inputs ?? const [10000, 50000, 100000, 200000, 272000, 500000];
  return [for (final input in samples) _contextPoint(model, config, input)];
}

ContextSensitivityPoint _contextPoint(
  ModelSpec model,
  PlannerConfig config,
  double input,
) {
  final next = config.copyWith(inputPerRequest: input);
  return ContextSensitivityPoint(
    inputTokens: input,
    unitCost: effectiveUnitCost(model, next),
    longContext: model.usesLongContext(input),
  );
}

/// 缓存写入相对普通输入的额外成本，需要多少次复用才能回本。
double? cacheWriteBreakEvenReuses(ModelSpec model, PlannerConfig config) {
  final pricing = resolvedPricing(model, config);
  final input = pricing.input;
  final cache = pricing.cacheInput;
  final write = pricing.writePrice(
    extended: config.cacheTtl == CacheTtl.extended,
  );
  if (write <= input || input <= cache) return null;
  final extra = write - input;
  final savingPerReuse = input - cache;
  if (savingPerReuse <= 0) return null;
  return extra / savingPerReuse;
}
