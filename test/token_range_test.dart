import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'range-test',
    name: 'Range Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig config({double cache = 0.5}) => PlannerConfig(
    budget: 10,
    inputPerRequest: 1000,
    outputPerRequest: 100,
    cacheHitRate: cache,
    mix: const [MixEntry(modelId: 'range-test', weight: 1)],
  );

  test('缓存率上下波动会形成 token 区间', () {
    final range = tokenRange(
      config: config(),
      models: const [model],
      delta: 0.1,
    );
    expect(range.low, lessThan(range.mid));
    expect(range.high, greaterThan(range.mid));
    expect(range.delta, closeTo(0.1, 1e-9));
  });

  test('delta 为 0 时区间收窄为一个点', () {
    final range = tokenRange(config: config(), models: const [model], delta: 0);
    expect(range.low, closeTo(range.mid, 1e-6));
    expect(range.high, closeTo(range.mid, 1e-6));
  });

  test('接近 100% 缓存率时区间仍然有效', () {
    final range = tokenRange(
      config: config(cache: 0.95),
      models: const [model],
      delta: 0.1,
    );
    expect(range.low, lessThanOrEqualTo(range.mid));
    expect(range.high, greaterThanOrEqualTo(range.mid));
  });

  test('逐轮缓存曲线也参与区间估算', () {
    final curved = config(cache: 0.9).copyWith(
      calcMode: CalcMode.perTask,
      turnsPerTask: 5,
      contextGrowthPerTurn: 1000,
      cacheCurveEnabled: true,
      firstTurnCacheHitRate: 0.2,
      steadyCacheHitRate: 0.9,
    );
    final range = tokenRange(config: curved, models: const [model], delta: 0.1);
    expect(range.high, greaterThan(range.low));
  });
}
