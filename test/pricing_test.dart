import 'package:fish_rice/data/default_models.dart';
import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'tier-test',
    name: 'Tier Test',
    vendor: 'Test',
    cny: TokenPricing(
      cacheInput: 0.07,
      cacheWrite: 1.4,
      cacheWriteLong: 2.8,
      input: 0.7,
      output: 2.8,
    ),
    usd: TokenPricing(
      cacheInput: 0.01,
      cacheWrite: 0.2,
      cacheWriteLong: 0.4,
      input: 0.1,
      output: 0.4,
    ),
    peakMultiplier: 1,
    longContextTier: LongContextTier(
      threshold: 100000,
      inputMultiplier: 2,
      outputMultiplier: 2,
      cacheMultiplier: 2,
    ),
  );

  PlannerConfig config({
    double input = 50000,
    double output = 0,
    double cache = 0,
    double write = 0,
    CacheTtl ttl = CacheTtl.standard,
  }) => PlannerConfig(
    budget: 100,
    cacheHitRate: cache,
    cacheWriteShare: write,
    inputPerRequest: input,
    outputPerRequest: output,
    peakShare: 0,
    offPeakShare: 0,
    periodDays: 30,
    cacheTtl: ttl,
    mix: const [MixEntry(modelId: 'tier-test', weight: 1)],
  );

  test('输入达到阈值后整条请求使用长上下文价格', () {
    final low = computePlan(
      config: config(input: 90000),
      models: const [model],
    );
    final high = computePlan(
      config: config(input: 120000),
      models: const [model],
    );

    expect(low.usages.single.longContext, isFalse);
    expect(high.usages.single.longContext, isTrue);
    expect(high.blendedUnitCost, closeTo(low.blendedUnitCost * 2, 1e-9));
  });

  test('长时缓存写入 TTL 使用长时价格', () {
    final standardUnit = effectiveUnitCost(
      model,
      config(write: 1, ttl: CacheTtl.standard),
    );
    final extendedUnit = effectiveUnitCost(
      model,
      config(write: 1, ttl: CacheTtl.extended),
    );

    expect(extendedUnit, closeTo(standardUnit * 2, 1e-9));
  });

  test('长时写入价缺失时回退到短时价', () {
    const noLong = TokenPricing(
      cacheInput: 0.01,
      cacheWrite: 0.2,
      input: 0.1,
      output: 0.4,
    );
    expect(noLong.writePrice(extended: true), 0.2);
    expect(noLong.writePrice(extended: false), 0.2);
  });

  test('长上下文与长时写入价格可序列化', () {
    final copy = ModelSpec.fromJson(model.toJson());
    expect(copy.longContextTier!.threshold, 100000);
    expect(copy.usd.cacheWriteLong, closeTo(0.4, 1e-9));
    expect(
      copy.pricingFor(Currency.usd, inputTokens: 150000).input,
      closeTo(0.2, 1e-9),
    );
    expect(
      copy.pricingFor(Currency.usd, inputTokens: 50000).input,
      closeTo(0.1, 1e-9),
    );
  });

  test('缓存 TTL 配置可序列化', () {
    final copy = PlannerConfig.fromJson(
      const PlannerConfig(cacheTtl: CacheTtl.extended).toJson(),
    );
    expect(copy.cacheTtl, CacheTtl.extended);
    expect(PlannerConfig.fromJson(const {}).cacheTtl, CacheTtl.standard);
  });

  test('上下文窗口可序列化并覆盖大部分内置模型', () {
    final copy = ModelSpec.fromJson(
      model.copyWith(contextWindow: 1000000).toJson(),
    );
    expect(copy.contextWindow, 1000000);
    expect(
      kDefaultModels.where((item) => item.contextWindow != null).length,
      greaterThanOrEqualTo(30),
    );
  });
}
