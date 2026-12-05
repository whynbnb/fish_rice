import 'package:fish_rice/data/default_models.dart';
import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const models = kDefaultModels;

  PlannerConfig baseConfig({
    double budget = 100,
    Currency currency = Currency.usd,
    double cache = 0.6,
    double write = 0,
    double input = 20000,
    double output = 2000,
    double peak = 0,
    double offPeak = 0,
    int days = 30,
    MixMode mode = MixMode.budgetShare,
    List<MixEntry>? mix,
  }) {
    return PlannerConfig(
      budget: budget,
      currency: currency,
      cacheHitRate: cache,
      cacheWriteShare: write,
      inputPerRequest: input,
      outputPerRequest: output,
      peakShare: peak,
      offPeakShare: offPeak,
      periodDays: days,
      mixMode: mode,
      mix: mix ?? const [MixEntry(modelId: kBaseModelId, weight: 1)],
    );
  }

  test('DeepSeek 单模型结果符合手算', () {
    final plan = computePlan(config: baseConfig(), models: models);
    // 每条请求成本 = (20000 * (0.6*0.003 + 0.4*0.15) + 2000*0.6) / 1e6
    // = (1236 + 1200) / 1e6 = 0.002436
    final costPerRequest = plan.totalSpend / plan.totalRequests;
    expect(costPerRequest, closeTo(0.002436, 1e-9));
    expect(plan.totalTokens, closeTo(100 / 0.1107272727 * 1e6, 1));
    expect(plan.totalRequests, closeTo(100 / 0.002436, 0.01));
    expect(plan.totalSpend, closeTo(100, 0.001));
    expect(plan.dailyTokens, closeTo(plan.totalTokens / 30, 0.01));
    expect(plan.blendedMultiplier, closeTo(1, 1e-9));
  });

  test('100% 缓存命中显著增加 token', () {
    final plan = computePlan(config: baseConfig(cache: 1), models: models);
    // 单位成本 = (20000*0.003 + 2000*0.6)/22000 = 0.0572727 / 1M
    expect(plan.totalTokens, closeTo(100 / 0.057272727 * 1e6, 10));
    expect(plan.cacheSavings, greaterThan(0));
  });

  test('峰时 100% 让成本翻倍', () {
    final normal = computePlan(config: baseConfig(), models: models);
    final peak = computePlan(config: baseConfig(peak: 1), models: models);
    expect(peak.totalTokens, closeTo(normal.totalTokens / 2, 1));
    expect(peak.totalSpend, closeTo(100, 0.01));
  });

  test('倍率等于有效单价之比', () {
    final ds = models.firstWhere((m) => m.id == kBaseModelId);
    final glm = models.firstWhere((m) => m.id == 'glm-5.3');
    final config = baseConfig();
    final expected =
        effectiveUnitCost(glm, config) / effectiveUnitCost(ds, config);
    final plan = computePlan(
      config: baseConfig(mix: const [MixEntry(modelId: 'glm-5.3', weight: 1)]),
      models: models,
    );
    expect(expected, greaterThan(1));
    expect(plan.usages.single.multiplier, closeTo(expected, 1e-9));
  });

  test('隐藏基准模型后倍率仍以 DeepSeek 为基准', () {
    final ds = models.firstWhere((m) => m.id == kBaseModelId);
    final glm = models.firstWhere((m) => m.id == 'glm-5.3');
    final config = baseConfig(
      mix: const [MixEntry(modelId: 'glm-5.3', weight: 1)],
    );

    final visibleOnly = computePlan(config: config, models: [glm]);
    final withAll = computePlan(
      config: config,
      models: [glm],
      allModels: models,
    );

    expect(visibleOnly.usages.single.multiplier, closeTo(1, 1e-9));
    expect(
      withAll.usages.single.multiplier,
      closeTo(
        effectiveUnitCost(glm, config) / effectiveUnitCost(ds, config),
        1e-9,
      ),
    );
  });

  test('预算份额混搭：每份预算各自算 token', () {
    const mix = [
      MixEntry(modelId: kBaseModelId, weight: 0.7),
      MixEntry(modelId: 'glm-5.3', weight: 0.3),
    ];
    final plan = computePlan(
      config: baseConfig(mix: mix),
      models: models,
    );
    expect(plan.usages.length, 2);
    expect(plan.usages[0].spend, closeTo(70, 0.001));
    expect(plan.usages[1].spend, closeTo(30, 0.001));
    final dsModel = models.firstWhere((m) => m.id == kBaseModelId);
    final glmModel = models.firstWhere((m) => m.id == 'glm-5.3');
    final expectedRatio =
        70 *
        effectiveUnitCost(glmModel, baseConfig()) /
        (30 * effectiveUnitCost(dsModel, baseConfig()));
    expect(
      plan.usages[0].totalTokens / plan.usages[1].totalTokens,
      closeTo(expectedRatio, 0.01),
    );
  });

  test('用量份额混搭：总成本等于预算', () {
    const mix = [
      MixEntry(modelId: kBaseModelId, weight: 0.7),
      MixEntry(modelId: 'glm-5.3', weight: 0.3),
    ];
    final plan = computePlan(
      config: baseConfig(mix: mix, mode: MixMode.usageShare),
      models: models,
    );
    expect(plan.totalSpend, closeTo(100, 0.001));
    expect(plan.usages[1].totalTokens, closeTo(plan.totalTokens * 0.3, 1));
  });

  test('模型倍率作用到价格', () {
    const model = ModelSpec(
      id: 'discount-test',
      name: 'Discount Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
    );
    const mix = [MixEntry(modelId: 'discount-test', weight: 1)];
    final base = computePlan(
      config: baseConfig(mix: mix),
      models: const [model],
    );
    final adjusted = computePlan(
      config: baseConfig(mix: mix),
      models: [model.copyWith(priceMultiplier: 1.2)],
    );
    expect(
      adjusted.blendedUnitCost,
      closeTo(base.blendedUnitCost * 1.2, 0.0001),
    );
    expect(adjusted.totalTokens, closeTo(base.totalTokens / 1.2, 1));
  });

  test('峰谷占比按时段加权', () {
    const model = ModelSpec(
      id: 'peak-test',
      name: 'Peak Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 2,
      offPeakMultiplier: 0.5,
    );
    const mix = [MixEntry(modelId: 'peak-test', weight: 1)];
    final flat = computePlan(
      config: baseConfig(mix: mix),
      models: const [model],
    );
    final mixed = computePlan(
      config: baseConfig(mix: mix, peak: 0.4, offPeak: 0.4),
      models: const [model],
    );
    // 0.4 * 2 + 0.4 * 0.5 + 0.2 * 1 = 1.2
    expect(mixed.blendedUnitCost, closeTo(flat.blendedUnitCost * 1.2, 0.0001));
  });

  test('缓存写入价格参与计算', () {
    const model = ModelSpec(
      id: 'write-test',
      name: 'Write Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, cacheWrite: 2, input: 1, output: 4),
    );
    PlannerConfig config(double share) => baseConfig(
      cache: 0,
      write: share,
      mix: const [MixEntry(modelId: 'write-test', weight: 1)],
    );
    final none = computePlan(config: config(0), models: const [model]);
    final half = computePlan(config: config(0.5), models: const [model]);
    // 输入有效单价 = 0.5 * 1 + 0.5 * 2 = 1.5
    expect(
      half.blendedUnitCost,
      closeTo((20000 * 1.5 + 2000 * 4) / 22000, 0.0001),
    );
    expect(half.totalTokens, lessThan(none.totalTokens));
    expect(half.usages.single.cacheWriteCost, greaterThan(0));
  });

  test('缓存净省扣除写入溢价', () {
    const model = ModelSpec(
      id: 'write-savings-test',
      name: 'Write Savings Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, cacheWrite: 2, input: 1, output: 4),
    );
    final plan = computePlan(
      config: baseConfig(
        cache: 0.5,
        write: 0.5,
        input: 10000,
        output: 0,
        mix: const [MixEntry(modelId: 'write-savings-test', weight: 1)],
      ),
      models: const [model],
    );
    final usage = plan.usages.single;
    final writeTokens = usage.uncachedInputTokens * 0.5;
    final expected =
        (usage.cachedInputTokens * (1 - 0.1) + writeTokens * (1 - 2)) / 1e6;

    expect(plan.cacheSavings, closeTo(expected, 1e-9));
    expect(plan.cacheSavings, lessThan(usage.cachedInputTokens * 0.9 / 1e6));
  });

  test('免费模型被单独标记而不是静默丢弃', () {
    final base = models.firstWhere((m) => m.id == kBaseModelId);
    const free = ModelSpec(
      id: 'free-test',
      name: 'Free Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing.zero,
      peakMultiplier: 1,
    );
    final plan = computePlan(
      config: baseConfig(
        mix: const [
          MixEntry(modelId: kBaseModelId, weight: 1),
          MixEntry(modelId: 'free-test', weight: 1),
        ],
      ),
      models: [base, free],
    );

    expect(plan.usages.any((usage) => usage.model.id == 'free-test'), isFalse);
    expect(plan.freeModels.single.id, 'free-test');
    expect(plan.totalTokens, greaterThan(0));
  });

  test('只有免费模型时计划仍被视为可用', () {
    const free = ModelSpec(
      id: 'free-only',
      name: 'Free Only',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing.zero,
      peakMultiplier: 1,
    );
    final plan = computePlan(
      config: baseConfig(
        mix: const [MixEntry(modelId: 'free-only', weight: 1)],
      ),
      models: const [free],
    );

    expect(plan.isEmpty, isFalse);
    expect(plan.freeModels.single.id, 'free-only');
    expect(plan.totalTokens, 0);
  });

  test('人民币价格独立生效', () {
    const custom = ModelSpec(
      id: 'cny-test',
      name: 'CNY Test',
      vendor: 'Test',
      cny: TokenPricing(cacheInput: 0.02, input: 1, output: 4),
      usd: TokenPricing(cacheInput: 0.003, input: 0.15, output: 0.6),
    );
    final plan = computePlan(
      config: baseConfig(
        currency: Currency.cny,
        mix: const [MixEntry(modelId: 'cny-test', weight: 1)],
      ),
      models: const [custom],
    );
    expect(plan.totalSpend, closeTo(100, 0.01));
    expect(plan.totalTokens, greaterThan(0));
  });
}
