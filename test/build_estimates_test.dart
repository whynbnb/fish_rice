import 'package:fish_rice/logic/build_estimates.dart';
import 'package:fish_rice/logic/calculator.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('按请求数换算任务量', () {
    final estimates = buildEstimates(120);
    expect(estimates, hasLength(kBuildTaskTypes.length));
    expect(estimates[0].count, closeTo(120, 1e-9));
    expect(estimates[1].count, closeTo(40, 1e-9));
    expect(estimates[2].count, closeTo(20, 1e-9));
    expect(estimates[3].count, closeTo(10, 1e-9));
    expect(estimates[4].count, closeTo(5, 1e-9));
  });

  test('没有请求时任务量为 0', () {
    expect(buildEstimates(0).every((item) => item.count == 0), isTrue);
    expect(buildEstimates(-10).every((item) => item.count == 0), isTrue);
  });

  test('按任务模式应使用任务数而不是轮次', () {
    const model = ModelSpec(
      id: 'build-task-test',
      name: 'Build Task Test',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
    );
    final config = PlannerConfig(
      budget: 10,
      cacheHitRate: 0,
      inputPerRequest: 1000,
      outputPerRequest: 100,
      calcMode: CalcMode.perTask,
      turnsPerTask: 5,
      contextGrowthPerTurn: 1000,
      mix: const [MixEntry(modelId: 'build-task-test', weight: 1)],
    );
    final plan = computePlan(config: config, models: const [model]);

    final estimates = buildEstimates(plan.totalTasks);
    expect(estimates.first.count, closeTo(plan.totalTasks, 1e-9));
    expect(estimates.first.count, lessThan(plan.totalRequests));
  });
}
