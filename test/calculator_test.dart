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
    double input = 20000,
    double output = 2000,
    double peak = 0,
    int days = 30,
    MixMode mode = MixMode.budgetShare,
    List<MixEntry>? mix,
  }) {
    return PlannerConfig(
      budget: budget,
      currency: currency,
      cacheHitRate: cache,
      inputPerRequest: input,
      outputPerRequest: output,
      peakShare: peak,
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
    final plan = computePlan(
      config: baseConfig(cache: 1),
      models: models,
    );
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

  test('GLM 是 DeepSeek 的 2 倍', () {
    const mix = [MixEntry(modelId: 'glm-2x', weight: 1)];
    final plan = computePlan(config: baseConfig(mix: mix), models: models);
    expect(plan.usages.single.multiplier, closeTo(2, 1e-9));
  });

  test('预算份额混搭：每份预算各自算 token', () {
    const mix = [
      MixEntry(modelId: kBaseModelId, weight: 0.7),
      MixEntry(modelId: 'glm-2x', weight: 0.3),
    ];
    final plan = computePlan(config: baseConfig(mix: mix), models: models);
    expect(plan.usages.length, 2);
    expect(plan.usages[0].spend, closeTo(70, 0.001));
    expect(plan.usages[1].spend, closeTo(30, 0.001));
    final ds = plan.usages[0];
    final glm = plan.usages[1];
    expect(ds.totalTokens / glm.totalTokens, closeTo(70 / 30 * 2, 0.01));
  });

  test('用量份额混搭：总成本等于预算', () {
    const mix = [
      MixEntry(modelId: kBaseModelId, weight: 0.7),
      MixEntry(modelId: 'glm-2x', weight: 0.3),
    ];
    final plan = computePlan(
      config: baseConfig(mix: mix, mode: MixMode.usageShare),
      models: models,
    );
    expect(plan.totalSpend, closeTo(100, 0.001));
    expect(plan.usages[1].totalTokens, closeTo(plan.totalTokens * 0.3, 1));
  });

  test('人民币价格独立生效', () {
    final plan = computePlan(
      config: baseConfig(currency: Currency.cny),
      models: models,
    );
    // 每条请求 = (20000*(0.6*0.02+0.4*1) + 2000*4)/1e6 = (0.00824*20000+8000)/1e6
    expect(plan.totalSpend, closeTo(100, 0.01));
    expect(plan.totalTokens, greaterThan(0));
  });
}
