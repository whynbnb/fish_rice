import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'session-test',
    name: 'Session Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig taskConfig({
    int turns = 5,
    double initial = 1000,
    double growth = 1000,
    double output = 100,
    bool compaction = false,
    int compactionTurn = 4,
    double compacted = 500,
    double cache = 0,
  }) => PlannerConfig(
    budget: 10,
    cacheHitRate: cache,
    inputPerRequest: initial,
    outputPerRequest: output,
    calcMode: CalcMode.perTask,
    turnsPerTask: turns,
    contextGrowthPerTurn: growth,
    compactionEnabled: compaction,
    compactionTurn: compactionTurn,
    compactedContextTokens: compacted,
    peakShare: 0,
    offPeakShare: 0,
    periodDays: 30,
    mix: const [MixEntry(modelId: 'session-test', weight: 1)],
  );

  test('每任务累计输入按轮次增长', () {
    final config = taskConfig();
    // 1000 + 2000 + 3000 + 4000 + 5000
    expect(sessionInputTokens(config), closeTo(15000, 1e-9));
  });

  test('按任务模式的每任务成本与任务数', () {
    final config = taskConfig();
    // 输入 15000 × 1 + 输出 500 × 4 = 17000 / 1M = 0.017
    final expectedCost = (15000 * 1 + 500 * 4) / 1e6;
    final unit = effectiveUnitCost(model, config);
    expect(unit, closeTo(expectedCost / 15500 * 1e6, 1e-9));

    final plan = computePlan(config: config, models: const [model]);
    expect(plan.mode, CalcMode.perTask);
    expect(plan.totalTasks, closeTo(10 / expectedCost, 0.01));
    expect(plan.totalRequests, closeTo(10 / expectedCost * 5, 0.05));
    expect(plan.dailyTasks, closeTo(plan.totalTasks / 30, 1e-9));
    expect(plan.tokensPerTask, closeTo(15500, 0.5));
  });

  test('上下文压缩降低累计输入与总成本', () {
    final plain = taskConfig(turns: 10);
    final compacted = taskConfig(turns: 10, compaction: true);

    expect(sessionInputTokens(plain), closeTo(55000, 1e-9));
    expect(sessionInputTokens(compacted), closeTo(30500, 1e-9));

    final plainPlan = computePlan(config: plain, models: const [model]);
    final compactedPlan = computePlan(config: compacted, models: const [model]);
    expect(compactedPlan.totalTasks, greaterThan(plainPlan.totalTasks));
    expect(compactedPlan.compactionCost, greaterThan(0));
  });

  test('上下文增长后跨过阈值会触发长上下文档位', () {
    const tiered = ModelSpec(
      id: 'session-test',
      name: 'Session Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
      longContextTier: LongContextTier(
        threshold: 5000,
        inputMultiplier: 2,
        outputMultiplier: 2,
        cacheMultiplier: 2,
      ),
    );
    final config = taskConfig();
    final plan = computePlan(config: config, models: const [tiered]);
    expect(plan.usages.single.longContext, isTrue);
    expect(
      effectiveUnitCost(tiered, config),
      greaterThan(effectiveUnitCost(model, config)),
    );
  });

  test('任务配置可序列化', () {
    final copy = PlannerConfig.fromJson(taskConfig(compaction: true).toJson());
    expect(copy.calcMode, CalcMode.perTask);
    expect(copy.turnsPerTask, 5);
    expect(copy.contextGrowthPerTurn, 1000);
    expect(copy.compactionEnabled, isTrue);
    expect(copy.compactionTurn, 4);
    expect(copy.compactedContextTokens, 500);
  });
}
