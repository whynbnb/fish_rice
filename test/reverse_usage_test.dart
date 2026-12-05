import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'reverse-test',
    name: 'Reverse Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig config({CalcMode mode = CalcMode.perRequest}) => PlannerConfig(
    inputPerRequest: 1000,
    outputPerRequest: 100,
    cacheHitRate: 0,
    calcMode: mode,
    turnsPerTask: 5,
    contextGrowthPerTurn: 1000,
    mix: const [MixEntry(modelId: 'reverse-test', weight: 1)],
  );

  test('按目标请求反算成本与 token', () {
    final result = estimateUsageCost(
      model: model,
      config: config(),
      targetUnits: 10000,
    );

    // 单请求成本 0.0014，token 1100
    expect(result.cost, closeTo(14, 1e-9));
    expect(result.tokens, closeTo(11e6, 1e-3));
    expect(result.units, closeTo(10000, 1e-9));
    expect(result.requests, closeTo(10000, 1e-9));
  });

  test('按目标 token 反算请求数与成本', () {
    final result = estimateUsageCost(
      model: model,
      config: config(),
      targetTokens: 1.1e9,
    );

    expect(result.units, closeTo(1e6, 1e-3));
    expect(result.cost, closeTo(1400, 1e-6));
    expect(result.requests, closeTo(1e6, 1e-3));
  });

  test('按任务反算会乘上每任务轮次', () {
    final result = estimateUsageCost(
      model: model,
      config: config(mode: CalcMode.perTask),
      targetUnits: 1000,
    );

    // 每任务：输入 15000 + 输出 500，成本 0.017
    expect(result.cost, closeTo(17, 1e-9));
    expect(result.tokens, closeTo(15.5e6, 1e-3));
    expect(result.requests, closeTo(5000, 1e-9));
  });

  test('免费模型成本为 0 但仍然有效', () {
    const free = ModelSpec(
      id: 'free',
      name: 'Free',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0, input: 0, output: 0),
      peakMultiplier: 1,
    );
    final result = estimateUsageCost(
      model: free,
      config: config(),
      targetUnits: 10000,
    );
    expect(result.isValid, isTrue);
    expect(result.cost, 0);
    expect(result.tokens, greaterThan(0));
  });
}
