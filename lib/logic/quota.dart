import 'dart:math' as math;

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
  // 套餐额度、月费和回本点都以美元计价，因此单价也必须按美元计算，
  // 不能跟随界面展示币种，否则人民币模式下会整体偏差一个汇率。
  final unit = estimateUnit(model, config.copyWith(currency: Currency.usd));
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

/// 按每天匀速使用时，Go 的 5 小时 / 每周 / 每月窗口与超额成本估算。
class UsageSimulation {
  final double dailyTasks;
  final int dailyWindows;
  final double dailySpend;
  final double fiveHourLimitPerDay;
  final double weeklyLimitPerDay;
  final double monthlyLimitPerDay;
  final double coveredDailySpend;
  final double overflowDailySpend;
  final double sustainableTasksPerDay;

  /// 最先撞到的窗口：5 小时 / 每周 / 每月 / 未撞限。
  final String bottleneck;
  final double daysUntilCap;
  final double monthlyRequiredSpend;
  final double monthlyCostWithOverflow;
  final double paygCost;
  final double savings;
  final double effectiveCostPerTask;

  const UsageSimulation({
    required this.dailyTasks,
    required this.dailyWindows,
    required this.dailySpend,
    required this.fiveHourLimitPerDay,
    required this.weeklyLimitPerDay,
    required this.monthlyLimitPerDay,
    required this.coveredDailySpend,
    required this.overflowDailySpend,
    required this.sustainableTasksPerDay,
    required this.bottleneck,
    required this.daysUntilCap,
    required this.monthlyRequiredSpend,
    required this.monthlyCostWithOverflow,
    required this.paygCost,
    required this.savings,
    required this.effectiveCostPerTask,
  });

  bool get hitsLimit => overflowDailySpend > 0;
}

UsageSimulation simulateUsage(QuotaEstimate quota, PlanConfig plan) {
  final dailyTasks = math.max(0.0, plan.dailyTasks);
  final windows = plan.dailyWindows.clamp(1, 24);
  final unitCost = quota.unit.cost;
  final dailySpend = dailyTasks * unitCost;

  final fiveHourLimitPerDay =
      quota.allowance * PlanConfig.fiveHourShare * windows;
  final weeklyLimitPerDay = quota.allowance * PlanConfig.weeklyShare / 7;
  final monthlyLimitPerDay = quota.allowance * PlanConfig.monthlyShare / 30;
  final coveredDailySpend = math.min(
    dailySpend,
    math.min(
      fiveHourLimitPerDay,
      math.min(weeklyLimitPerDay, monthlyLimitPerDay),
    ),
  );
  final overflowDailySpend = math.max(0.0, dailySpend - coveredDailySpend);

  var bottleneck = '未撞限';
  var daysUntilCap = double.infinity;
  if (dailySpend > 0) {
    if (dailySpend > fiveHourLimitPerDay) {
      bottleneck = '5 小时';
      daysUntilCap = 1;
    } else if (dailySpend > weeklyLimitPerDay) {
      bottleneck = '每周';
      daysUntilCap = quota.allowance * PlanConfig.weeklyShare / dailySpend;
    } else if (dailySpend > monthlyLimitPerDay) {
      bottleneck = '每月';
      daysUntilCap = quota.allowance * PlanConfig.monthlyShare / dailySpend;
    }
  }

  final monthlyRequiredSpend = dailySpend * 30;
  final overflowSpend = plan.overflowToPayg ? overflowDailySpend * 30 : 0.0;
  final monthlyCostWithOverflow = plan.price + overflowSpend;
  final paygCost = monthlyRequiredSpend;
  final savings = paygCost - monthlyCostWithOverflow;
  final effectiveCostPerTask = dailyTasks <= 0
      ? 0.0
      : monthlyCostWithOverflow / (dailyTasks * 30);
  final sustainableTasksPerDay = unitCost <= 0
      ? 0.0
      : coveredDailySpend / unitCost;

  return UsageSimulation(
    dailyTasks: dailyTasks,
    dailyWindows: windows,
    dailySpend: dailySpend,
    fiveHourLimitPerDay: fiveHourLimitPerDay,
    weeklyLimitPerDay: weeklyLimitPerDay,
    monthlyLimitPerDay: monthlyLimitPerDay,
    coveredDailySpend: coveredDailySpend,
    overflowDailySpend: overflowDailySpend,
    sustainableTasksPerDay: sustainableTasksPerDay,
    bottleneck: bottleneck,
    daysUntilCap: daysUntilCap,
    monthlyRequiredSpend: monthlyRequiredSpend,
    monthlyCostWithOverflow: monthlyCostWithOverflow,
    paygCost: paygCost,
    savings: savings,
    effectiveCostPerTask: effectiveCostPerTask,
  );
}
