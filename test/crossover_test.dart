import 'package:fish_rice/logic/crossover.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:fish_rice/models/planner_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PlannerConfig config({double input = 1000, double output = 0}) =>
      PlannerConfig(
        inputPerRequest: input,
        outputPerRequest: output,
        cacheHitRate: 0.5,
        mix: const [],
      );

  test('缓存率交叉点可以求出来，并判断两侧谁更便宜', () {
    const a = ModelSpec(
      id: 'a',
      name: 'A',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 0),
      peakMultiplier: 1,
    );
    const b = ModelSpec(
      id: 'b',
      name: 'B',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.4, input: 0.8, output: 0),
      peakMultiplier: 1,
    );

    final crossover = cacheCrossover(a, b, config(output: 0));
    // A(h) = 1 - 0.9h, B(h) = 0.8 - 0.4h -> h = 0.4
    expect(crossover.hasCross, isTrue);
    expect(crossover.rate, closeTo(0.4, 1e-9));
    expect(crossover.aCheaperAtZero, isFalse);
  });

  test('一方始终更便宜时没有缓存率交叉', () {
    const a = ModelSpec(
      id: 'a',
      name: 'A',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 0),
      peakMultiplier: 1,
    );
    const b = ModelSpec(
      id: 'b',
      name: 'B',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.2, input: 2, output: 0),
      peakMultiplier: 1,
    );

    final crossover = cacheCrossover(a, b, config());
    expect(crossover.hasCross, isFalse);
    expect(crossover.aCheaperAtZero, isTrue);
  });

  test('长上下文阶梯会造成输入长度交叉', () {
    const a = ModelSpec(
      id: 'a',
      name: 'A',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
    );
    const b = ModelSpec(
      id: 'b',
      name: 'B',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.08, input: 0.8, output: 3.2),
      peakMultiplier: 1,
      longContextTier: LongContextTier(
        threshold: 200000,
        inputMultiplier: 2,
        outputMultiplier: 2,
        cacheMultiplier: 2,
      ),
    );

    final crossover = inputCrossover(a, b, config(output: 1000));
    expect(crossover.hasCross, isTrue);
    expect(crossover.aCheaperBelow, isFalse);
    expect(crossover.firstCrossover, greaterThan(100000));
    expect(crossover.firstCrossover, lessThanOrEqualTo(200000));
  });

  test('输入长度范围内没有交叉时保持同一赢家', () {
    const a = ModelSpec(
      id: 'a',
      name: 'A',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.1, input: 1, output: 4),
      peakMultiplier: 1,
    );
    const b = ModelSpec(
      id: 'b',
      name: 'B',
      vendor: 'Test',
      cny: TokenPricing.zero,
      usd: TokenPricing(cacheInput: 0.2, input: 2, output: 8),
      peakMultiplier: 1,
    );

    final crossover = inputCrossover(a, b, config(output: 1000));
    expect(crossover.hasCross, isFalse);
    expect(crossover.aCheaperBelow, isTrue);
  });
}
