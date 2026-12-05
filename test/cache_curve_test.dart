import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'cache-test',
    name: 'Cache Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig config({bool curve = true, CalcMode mode = CalcMode.perTask}) =>
      PlannerConfig(
        budget: 10,
        cacheHitRate: 0.95,
        cacheCurveEnabled: curve,
        firstTurnCacheHitRate: 0.2,
        steadyCacheHitRate: 0.95,
        cacheRampTurns: 3,
        calcMode: mode,
        turnsPerTask: 5,
        inputPerRequest: 1000,
        outputPerRequest: 100,
        contextGrowthPerTurn: 1000,
        mix: const [MixEntry(modelId: 'cache-test', weight: 1)],
      );

  test('逐轮缓存率首轮低、之后线性爬升到稳定值', () {
    final c = config();
    expect(cacheRateForTurn(c, 1), closeTo(0.2, 1e-9));
    expect(cacheRateForTurn(c, 2), closeTo(0.575, 1e-9));
    expect(cacheRateForTurn(c, 3), closeTo(0.95, 1e-9));
    expect(cacheRateForTurn(c, 5), closeTo(0.95, 1e-9));
  });

  test('按请求或关闭曲线时使用固定缓存率', () {
    expect(
      cacheRateForTurn(config(mode: CalcMode.perRequest), 1),
      closeTo(0.95, 1e-9),
    );
    expect(cacheRateForTurn(config(curve: false), 1), closeTo(0.95, 1e-9));
  });

  test('逐轮曲线降低早期缓存，任务成本高于全稳定缓存', () {
    final flat = computePlan(
      config: config(curve: false),
      models: const [model],
    );
    final curved = computePlan(config: config(), models: const [model]);

    expect(curved.totalTasks, lessThan(flat.totalTasks));
    expect(
      curved.totalSpend / curved.totalTasks,
      greaterThan(flat.totalSpend / flat.totalTasks),
    );
  });

  test('逐轮明细包含每轮命中率与成本', () {
    final points = taskTurnBreakdown(model, config());
    expect(points, hasLength(5));
    expect(points.first.cacheHitRate, closeTo(0.2, 1e-9));
    expect(points.last.cacheHitRate, closeTo(0.95, 1e-9));
    expect(points.first.cost, greaterThan(0));
    expect(points.first.contextTokens, closeTo(1000, 1e-9));
  });

  test('压缩后缓存曲线从首轮重新开始', () {
    final compacted = config().copyWith(
      compactionEnabled: true,
      compactionTurn: 3,
      compactedContextTokens: 500,
    );
    final points = taskTurnBreakdown(model, compacted);

    expect(points[1].cacheHitRate, closeTo(0.575, 1e-9));
    expect(points[2].cacheHitRate, closeTo(0.2, 1e-9));
    expect(points[3].cacheHitRate, closeTo(0.575, 1e-9));
    expect(points[4].cacheHitRate, closeTo(0.95, 1e-9));
  });

  test('逐轮缓存配置可序列化', () {
    final copy = PlannerConfig.fromJson(config().toJson());
    expect(copy.cacheCurveEnabled, isTrue);
    expect(copy.firstTurnCacheHitRate, closeTo(0.2, 1e-9));
    expect(copy.steadyCacheHitRate, closeTo(0.95, 1e-9));
    expect(copy.cacheRampTurns, 3);
  });
}
