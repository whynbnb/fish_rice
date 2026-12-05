import '../models/model_spec.dart';
import '../models/plan_config.dart';
import '../models/planner_config.dart';
import 'calculator.dart';

/// 一个窗口内能使用的额度、token、请求与任务。
class QuotaWindowEstimate {
  final String label;
  final double share;
  final double allowance;
  final double units;
  final double requests;
  final double tokens;

  const QuotaWindowEstimate({
    required this.label,
    required this.share,
    required this.allowance,
    required this.units,
    required this.requests,
    required this.tokens,
  });
}

class QuotaEstimate {
  final double allowance;
  final double price;
  final double valueMultiplier;
  final double breakEvenUnits;
  final double breakEvenTokens;
  final UnitEstimate unit;
  final List<QuotaWindowEstimate> windows;

  const QuotaEstimate({
    required this.allowance,
    required this.price,
    required this.valueMultiplier,
    required this.breakEvenUnits,
    required this.breakEvenTokens,
    required this.unit,
    required this.windows,
  });
}

/// 模型在指定套餐下的月度额度：优先使用模型专属额度，否则回退套餐默认值。
double modelAllowance(ModelSpec model, PlanConfig plan) {
  switch (plan.tier) {
    case PlanTier.go:
      return model.goAllowance ?? plan.allowance;
    case PlanTier.goPlus:
      return model.goPlusAllowance ?? plan.allowance;
    case PlanTier.custom:
      return plan.allowance;
  }
}

QuotaEstimate computeQuota({
  required ModelSpec model,
  required PlannerConfig config,
  required PlanConfig plan,
}) {
  final allowance = modelAllowance(model, plan);
  final unit = estimateUnit(model, config);
  final valueMultiplier = plan.price > 0 ? allowance / plan.price : 0.0;
  final breakEvenUnits = plan.price > 0 && unit.cost > 0
      ? plan.price / unit.cost
      : 0.0;

  QuotaWindowEstimate window(String label, double share) {
    final windowAllowance = allowance * share;
    final units = unit.cost > 0 ? windowAllowance / unit.cost : 0.0;
    return QuotaWindowEstimate(
      label: label,
      share: share,
      allowance: windowAllowance,
      units: units,
      requests: units * unit.turns,
      tokens: units * unit.tokens,
    );
  }

  return QuotaEstimate(
    allowance: allowance,
    price: plan.price,
    valueMultiplier: valueMultiplier,
    breakEvenUnits: breakEvenUnits,
    breakEvenTokens: breakEvenUnits * unit.tokens,
    unit: unit,
    windows: [
      window('5 小时', PlanConfig.fiveHourShare),
      window('每周', PlanConfig.weeklyShare),
      window('每月', PlanConfig.monthlyShare),
    ],
  );
}
