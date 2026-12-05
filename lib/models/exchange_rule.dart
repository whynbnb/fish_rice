import 'dart:math' as math;

import 'model_spec.dart';

/// 美元 → 人民币的换算规则。
///
/// 默认汇率锚定 DeepSeek 官方价：
/// Flash 的 $0.15 ↔ ¥1 隐含约 6.67，Pro 的 $1.98 ↔ ¥13.5 隐含约 6.82，
/// 因此默认取中值 6.70。汇率与取整精度都可以在设置里修改。
class ExchangeRule {
  static const double deepSeekAnchor = 6.70;

  /// 1 美元可换多少人民币。
  final double rate;

  /// 换算后保留的小数位。
  final int decimals;

  const ExchangeRule({this.rate = deepSeekAnchor, this.decimals = 4});

  static const List<double> presets = [
    6.6667, // DeepSeek Flash：¥1 ÷ $0.15
    6.70, // DeepSeek 中值（默认）
    6.8182, // DeepSeek Pro：¥13.5 ÷ $1.98
    7.20, // 市场参考汇率
  ];

  double convert(double usd) {
    if (!usd.isFinite || usd == 0) return 0;
    final scale = math.pow(10, decimals).toDouble();
    return (usd * rate * scale).round() / scale;
  }

  TokenPricing convertPricing(TokenPricing usd) => TokenPricing(
    cacheInput: convert(usd.cacheInput),
    cacheWrite: convert(usd.cacheWrite),
    cacheWriteLong: convert(usd.cacheWriteLong),
    input: convert(usd.input),
    output: convert(usd.output),
  );

  /// 把任意币种金额换算回美元，用于跨币种比较。
  double toUsd(double value, Currency currency) {
    if (currency == Currency.usd) return value;
    final safeRate = rate <= 0 || !rate.isFinite ? deepSeekAnchor : rate;
    return value / safeRate;
  }

  ExchangeRule copyWith({double? rate, int? decimals}) => ExchangeRule(
    rate: rate ?? this.rate,
    decimals: decimals ?? this.decimals,
  );

  Map<String, dynamic> toJson() => {'rate': rate, 'decimals': decimals};

  factory ExchangeRule.fromJson(Map<String, dynamic> json) {
    final rate = (json['rate'] as num?)?.toDouble() ?? deepSeekAnchor;
    final decimals = (json['decimals'] as num?)?.toInt() ?? 4;
    return ExchangeRule(
      rate: rate.isFinite && rate > 0 ? rate.clamp(0.1, 100.0) : deepSeekAnchor,
      decimals: decimals.clamp(0, 4),
    );
  }
}
