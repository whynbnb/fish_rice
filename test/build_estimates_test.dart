import 'package:fish_rice/logic/build_estimates.dart';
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
}
