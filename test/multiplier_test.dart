import 'package:fish_rice/ui/widgets/inputs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('倍率支持小数、整数和分数', () {
    expect(parseMultiplier('0.8'), closeTo(0.8, 1e-9));
    expect(parseMultiplier('2'), closeTo(2, 1e-9));
    expect(parseMultiplier('3/4'), closeTo(0.75, 1e-9));
    expect(parseMultiplier('3 / 4'), closeTo(0.75, 1e-9));
    expect(parseMultiplier('1 1/2'), closeTo(1.5, 1e-9));
    expect(parseMultiplier('1.2×'), closeTo(1.2, 1e-9));
    expect(parseMultiplier('2/0'), isNull);
    expect(parseMultiplier('abc'), isNull);
  });
}
