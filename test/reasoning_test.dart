import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const model = ModelSpec(
    id: 'reasoning-test',
    name: 'Reasoning Test',
    vendor: 'Test',
    cny: TokenPricing.zero,
    usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
    peakMultiplier: 1,
  );

  PlannerConfig config({
    CalcMode mode = CalcMode.perRequest,
    double reasoning = 50,
  }) => PlannerConfig(
    inputPerRequest: 1000,
    outputPerRequest: 100,
    reasoningTokensPerTurn: reasoning,
    cacheHitRate: 0,
    calcMode: mode,
    turnsPerTask: 5,
    contextGrowthPerTurn: 1000,
    mix: const [MixEntry(modelId: 'reasoning-test', weight: 1)],
  );

  test('推理 token 按输出价计入单请求成本', () {
    final unit = estimateUnit(model, config());
    // 输入 1000 × 1 + 输出 (100 + 50) × 4
    expect(unit.cost, closeTo(0.0016, 1e-12));
    expect(unit.tokens, closeTo(1150, 1e-9));
  });

  test('推理 token 按轮计入任务成本', () {
    final unit = estimateUnit(model, config(mode: CalcMode.perTask));
    // 输入 15000 × 1 + 输出 (100 + 50) × 5 × 4
    expect(unit.cost, closeTo(0.018, 1e-12));
    expect(unit.tokens, closeTo(15750, 1e-9));
  });

  test('关闭推理 token 后成本下降', () {
    final withReasoning = estimateUnit(model, config());
    final without = estimateUnit(model, config(reasoning: 0));
    expect(withReasoning.cost, greaterThan(without.cost));
    expect(withReasoning.tokens, greaterThan(without.tokens));
  });

  test('推理 token 配置可序列化', () {
    final copy = PlannerConfig.fromJson(config().toJson());
    expect(copy.reasoningTokensPerTurn, closeTo(50, 1e-9));
    expect(PlannerConfig.fromJson(const {}).reasoningTokensPerTurn, 0);
  });
}
