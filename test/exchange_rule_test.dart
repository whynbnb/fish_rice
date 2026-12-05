import 'package:fish_rice/models/exchange_rule.dart';
import 'package:fish_rice/models/model_spec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('人民币金额可按汇率换算回美元', () {
    const rule = ExchangeRule(rate: 7.2);
    expect(rule.toUsd(7.2, Currency.cny), closeTo(1, 1e-9));
    expect(rule.toUsd(1, Currency.usd), closeTo(1, 1e-9));
  });

  test('异常汇率回退到默认锚点', () {
    const rule = ExchangeRule(rate: 0);
    expect(rule.toUsd(6.7, Currency.cny), closeTo(1, 1e-9));
  });
}
