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
}
