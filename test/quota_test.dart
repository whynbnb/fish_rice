import 'package:fish_rice/logic/quota.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/plan_config.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'quota-test',
    name: 'Quota Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig config({CalcMode mode = CalcMode.perRequest}) => PlannerConfig(
    inputPerRequest: 1000,
    outputPerRequest: 100,
    cacheHitRate: 0,
    turnsPerTask: 5,
    contextGrowthPerTurn: 1000,
    calcMode: mode,
    mix: const [MixEntry(modelId: 'quota-test', weight: 1)],
  );

  test('Go 套餐按默认额度与窗口份额计算', () {
    final quota = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );

    expect(quota.allowance, 60);
    expect(quota.valueMultiplier, closeTo(6, 1e-9));
    expect(quota.unit.cost, closeTo(0.0014, 1e-12));
    expect(quota.unit.tokens, closeTo(1100, 1e-9));
    expect(quota.breakEvenUnits, closeTo(10 / 0.0014, 1e-6));
    expect(quota.windows[0].share, closeTo(0.2, 1e-9));
    expect(quota.windows[0].units, closeTo(12 / 0.0014, 1e-6));
    expect(quota.windows[0].requests, closeTo(12 / 0.0014, 1e-6));
    expect(quota.windows[2].tokens, closeTo(60 / 0.0014 * 1100, 1e-3));
  });

  test('套餐限额始终按美元计算，不受展示币种影响', () {
    final usd = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );
    final cny = computeQuota(
      model: model,
      config: config().copyWith(currency: Currency.cny),
      plan: PlanConfig.go,
    );

    expect(cny.unit.cost, closeTo(usd.unit.cost, 1e-12));
    expect(cny.breakEvenUnits, closeTo(usd.breakEvenUnits, 1e-9));
    expect(cny.breakEvenTokens, closeTo(usd.breakEvenTokens, 1e-6));
    expect(cny.windows[2].tokens, closeTo(usd.windows[2].tokens, 1e-6));
  });

  test('模型专属额度优先于套餐默认额度', () {
    final withAllowance = model.copyWith(
      goAllowance: 100,
      goPlusAllowance: 200,
    );

    expect(modelAllowance(withAllowance, PlanConfig.go), 100);
    expect(modelAllowance(withAllowance, PlanConfig.goPlus), 200);
    expect(modelAllowance(model, PlanConfig.go), 60);
    expect(modelAllowance(model, PlanConfig.goPlus), 180);

    final quota = computeQuota(
      model: withAllowance,
      config: config(),
      plan: PlanConfig.go,
    );
    expect(quota.allowance, 100);
  });

  test('按任务模式下窗口请求数等于任务数乘轮次', () {
    final quota = computeQuota(
      model: model,
      config: config(mode: CalcMode.perTask),
      plan: PlanConfig.go,
    );

    expect(quota.unit.turns, 5);
    expect(quota.unit.tokens, closeTo(15500, 1e-9));
    expect(quota.unit.cost, closeTo(0.017, 1e-12));
    expect(
      quota.windows[1].requests,
      closeTo(quota.windows[1].units * 5, 1e-9),
    );
  });

  test('套餐与模型额度可序列化', () {
    final plan = PlanConfig.fromJson(PlanConfig.goPlus.toJson());
    expect(plan.tier, PlanTier.goPlus);
    expect(plan.price, 40);
    expect(plan.allowance, 180);

    final spec = ModelSpec.fromJson(
      model.copyWith(goAllowance: 100, goPlusAllowance: 200).toJson(),
    );
    expect(spec.goAllowance, 100);
    expect(spec.goPlusAllowance, 200);
  });

  test('每天用量会识别 5 小时窗口为瓶颈并计算超额', () {
    final quota = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );
    final simulation = simulateUsage(
      quota,
      PlanConfig.go.copyWith(dailyTasks: 10000, dailyWindows: 1),
    );

    expect(simulation.dailySpend, closeTo(14, 1e-9));
    expect(simulation.fiveHourLimitPerDay, closeTo(12, 1e-9));
    expect(simulation.bottleneck, '5 小时');
    // 月度额度 60 摊到 30 天只有 2/天，超出 12/天。
    expect(simulation.coveredDailySpend, closeTo(2, 1e-9));
    expect(simulation.overflowDailySpend, closeTo(12, 1e-9));
    expect(simulation.monthlyCostWithOverflow, closeTo(370, 1e-9));
    expect(simulation.paygCost, closeTo(420, 1e-9));
    expect(simulation.savings, closeTo(50, 1e-9));
  });

  test('分散到多个窗口后会先撞每周上限', () {
    final quota = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );
    final simulation = simulateUsage(
      quota,
      PlanConfig.go.copyWith(dailyTasks: 10000, dailyWindows: 2),
    );

    expect(simulation.bottleneck, '每周');
    expect(simulation.weeklyLimitPerDay, closeTo(30 / 7, 1e-9));
    expect(simulation.coveredDailySpend, closeTo(2, 1e-9));
    expect(simulation.overflowDailySpend, closeTo(12, 1e-9));
  });

  test('用量低于额度时不撞限', () {
    final quota = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );
    final simulation = simulateUsage(
      quota,
      PlanConfig.go.copyWith(dailyTasks: 10, dailyWindows: 1),
    );

    expect(simulation.bottleneck, '未撞限');
    expect(simulation.overflowDailySpend, 0);
    expect(simulation.sustainableTasksPerDay, closeTo(10, 1e-9));
  });

  test('关闭超额付费后不再计入按量花费', () {
    final quota = computeQuota(
      model: model,
      config: config(),
      plan: PlanConfig.go,
    );
    final simulation = simulateUsage(
      quota,
      PlanConfig.go.copyWith(
        dailyTasks: 10000,
        dailyWindows: 1,
        overflowToPayg: false,
      ),
    );

    expect(simulation.monthlyCostWithOverflow, 10);
    expect(simulation.monthlyServedSpend, closeTo(60, 1e-9));
    expect(simulation.savings, closeTo(50, 1e-9));
  });
}
