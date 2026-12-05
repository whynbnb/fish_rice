import '../models/model_spec.dart';
import '../models/planner_config.dart';
import 'calculator.dart';

/// 两个模型在缓存率上的成本交叉点。
class CacheCrossover {
  final double? rate;

  /// 缓存率为 0 时 A 是否更便宜。
  final bool aCheaperAtZero;
  final double aCostAtZero;
  final double bCostAtZero;
  final double aCostAtOne;
  final double bCostAtOne;

  const CacheCrossover({
    required this.rate,
    required this.aCheaperAtZero,
    required this.aCostAtZero,
    required this.bCostAtZero,
    required this.aCostAtOne,
    required this.bCostAtOne,
  });

  bool get hasCross => rate != null;
}

CacheCrossover cacheCrossover(ModelSpec a, ModelSpec b, PlannerConfig config) {
  final flat = config.copyWith(cacheCurveEnabled: false);
  final a0 = effectiveUnitCost(a, flat.copyWith(cacheHitRate: 0));
  final a1 = effectiveUnitCost(a, flat.copyWith(cacheHitRate: 1));
  final b0 = effectiveUnitCost(b, flat.copyWith(cacheHitRate: 0));
  final b1 = effectiveUnitCost(b, flat.copyWith(cacheHitRate: 1));

  final diff0 = a0 - b0;
  final slope = (a1 - a0) - (b1 - b0);
  double? rate;
  if (slope.abs() > 1e-12) {
    final candidate = -diff0 / slope;
    if (candidate >= 0 && candidate <= 1) rate = candidate;
  }

  return CacheCrossover(
    rate: rate,
    aCheaperAtZero: a0 < b0,
    aCostAtZero: a0,
    bCostAtZero: b0,
    aCostAtOne: a1,
    bCostAtOne: b1,
  );
}

class InputCrossoverPoint {
  final double inputTokens;
  final double aCost;
  final double bCost;

  const InputCrossoverPoint({
    required this.inputTokens,
    required this.aCost,
    required this.bCost,
  });

  bool get aCheaper => aCost < bCost;
}

/// 两个模型在不同输入长度下的成本对比。
class InputCrossover {
  final List<InputCrossoverPoint> points;
  final double? firstCrossover;
  final bool aCheaperBelow;

  const InputCrossover({
    required this.points,
    required this.firstCrossover,
    required this.aCheaperBelow,
  });

  bool get hasCross => firstCrossover != null;
}

InputCrossover inputCrossover(
  ModelSpec a,
  ModelSpec b,
  PlannerConfig config, {
  List<double>? inputs,
}) {
  final thresholds = <double>[
    if (a.longContextTier != null) a.longContextTier!.threshold,
    if (b.longContextTier != null) b.longContextTier!.threshold,
  ];
  final sampleSet = <double>{
    ...(inputs ??
        const [10000, 25000, 50000, 100000, 200000, 272000, 500000, 1000000]),
    // 在阶梯阈值两侧各加一个采样点，才能准确识别跳变位置。
    for (final threshold in thresholds) ...[
      threshold - 1,
      threshold,
      threshold + 1,
    ],
  }..removeWhere((value) => value <= 0);
  final samples = sampleSet.toList()..sort();
  final points = [
    for (final input in samples)
      InputCrossoverPoint(
        inputTokens: input,
        aCost: effectiveUnitCost(a, config.copyWith(inputPerRequest: input)),
        bCost: effectiveUnitCost(b, config.copyWith(inputPerRequest: input)),
      ),
  ];
  double? crossover;
  for (var i = 1; i < points.length; i++) {
    final previous = points[i - 1];
    final current = points[i];
    if (previous.aCheaper == current.aCheaper) continue;

    // 如果反转发生在长上下文阈值两侧，直接报告阈值，避免在阶跃函数上
    // 用线性插值算出错误的「约 150K」。
    double? thresholdCross;
    for (final threshold in thresholds) {
      if (previous.inputTokens < threshold &&
          current.inputTokens >= threshold) {
        thresholdCross = threshold;
        break;
      }
    }
    if (thresholdCross != null) {
      crossover = thresholdCross;
      break;
    }

    final d0 = (previous.aCost - previous.bCost).abs();
    final d1 = (current.aCost - current.bCost).abs();
    final fraction = d0 + d1 <= 0 ? 0.5 : d0 / (d0 + d1);
    crossover =
        previous.inputTokens +
        (current.inputTokens - previous.inputTokens) * fraction;
    break;
  }

  return InputCrossover(
    points: points,
    firstCrossover: crossover,
    aCheaperBelow: points.isEmpty ? true : points.first.aCheaper,
  );
}
