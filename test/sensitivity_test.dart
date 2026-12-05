import 'package:fish_rice/logic/sensitivity.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'sensitivity-test',
    name: 'Sensitivity Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(
      cacheInput: 0.1,
      cacheWrite: 1.25,
      cacheWriteLong: 2.5,
      input: 1,
      output: 4,
    ),
    peakMultiplier: 1,
    longContextTier: LongContextTier(
      threshold: 100000,
      inputMultiplier: 2,
      outputMultiplier: 2,
      cacheMultiplier: 2,
    ),
  );

  PlannerConfig config() => const PlannerConfig(
    budget: 10,
    inputPerRequest: 20000,
    outputPerRequest: 1000,
    cacheHitRate: 0.5,
    peakShare: 0,
    offPeakShare: 0,
    mix: [MixEntry(modelId: 'sensitivity-test', weight: 1)],
  );

  test('缓存率越高，可用 token 越多', () {
    final points = cacheSensitivity(
      model: model,
      config: config(),
      rates: const [0, 0.5, 1],
    );

    expect(points, hasLength(3));
    expect(points[0].tokens, lessThan(points[1].tokens));
    expect(points[1].tokens, lessThan(points[2].tokens));
    expect(points[2].unitCost, lessThan(points[0].unitCost));
  });

  test('开启逐轮缓存曲线时缓存率扫描仍然生效', () {
    final curved = config().copyWith(
      calcMode: CalcMode.perTask,
      turnsPerTask: 5,
      contextGrowthPerTurn: 1000,
      cacheCurveEnabled: true,
      firstTurnCacheHitRate: 0.2,
      steadyCacheHitRate: 0.9,
    );
    final points = cacheSensitivity(
      model: model,
      config: curved,
      rates: const [0, 0.5, 1],
    );

    expect(points[0].tokens, lessThan(points[1].tokens));
    expect(points[1].tokens, lessThan(points[2].tokens));
  });

  test('输入长度跨过阈值后单价跳升并标记长上下文', () {
    final points = contextSensitivity(
      model: model,
      config: config(),
      inputs: const [50000, 200000],
    );

    expect(points[0].longContext, isFalse);
    expect(points[1].longContext, isTrue);
    expect(points[1].unitCost, greaterThan(points[0].unitCost));
  });

  test('缓存写入回本次数按写入溢价与缓存折扣计算', () {
    final standard = cacheWriteBreakEvenReuses(model, config());
    // (1.25 - 1) / (1 - 0.1) = 0.277...
    expect(standard, closeTo(0.25 / 0.9, 1e-9));

    final extended = cacheWriteBreakEvenReuses(
      model,
      config().copyWith(cacheTtl: CacheTtl.extended),
    );
    // (2.5 - 1) / (1 - 0.1) = 1.666...
    expect(extended, closeTo(1.5 / 0.9, 1e-9));
  });

  test('没有写入溢价时没有回本点', () {
    const noWrite = ModelSpec(
      id: 'no-write',
      name: 'No Write',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
    );
    expect(
      cacheWriteBreakEvenReuses(
        noWrite,
        config().copyWith(
          mix: const [MixEntry(modelId: 'no-write', weight: 1)],
        ),
      ),
      isNull,
    );
  });
}
