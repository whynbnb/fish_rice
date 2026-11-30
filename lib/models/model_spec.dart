import 'channel.dart';

enum Currency {
  cny,
  usd;

  String get symbol => this == Currency.cny ? '¥' : r'$';

  String get code => this == Currency.cny ? 'CNY' : 'USD';

  String get label => this == Currency.cny ? '人民币' : '美元';

  static Currency fromName(String? name) {
    return Currency.values.firstWhere(
      (c) => c.name == name,
      orElse: () => Currency.usd,
    );
  }
}

/// 每 100 万 tokens 的价格。
class TokenPricing {
  final double cacheInput;
  final double cacheWrite;
  final double input;
  final double output;

  const TokenPricing({
    required this.cacheInput,
    this.cacheWrite = 0,
    required this.input,
    required this.output,
  });

  static const zero =
      TokenPricing(cacheInput: 0, input: 0, output: 0);

  TokenPricing times(double factor) => TokenPricing(
        cacheInput: cacheInput * factor,
        cacheWrite: cacheWrite * factor,
        input: input * factor,
        output: output * factor,
      );

  Map<String, dynamic> toJson() => {
        'cacheInput': cacheInput,
        'cacheWrite': cacheWrite,
        'input': input,
        'output': output,
      };

  factory TokenPricing.fromJson(Map<String, dynamic> json) => TokenPricing(
        cacheInput: _asDouble(json['cacheInput']),
        cacheWrite: _asDouble(json['cacheWrite']),
        input: _asDouble(json['input']),
        output: _asDouble(json['output']),
      );

  bool get isZero =>
      cacheInput == 0 && cacheWrite == 0 && input == 0 && output == 0;
}

class ModelSpec {
  final String id;
  final String name;
  final String vendor;
  final String channelId;
  final TokenPricing cny;
  final TokenPricing usd;

  /// 峰时价格倍数，例如 2 表示峰时是平时两倍。
  final double peakMultiplier;

  /// 谷时价格倍数，例如 0.5 表示谷时半价。
  final double offPeakMultiplier;

  /// 折扣系数：1 为原价，0.8 为八折。
  final double discount;

  /// 加价倍数：1 为原价，1.2 表示在折扣后再乘 1.2。
  final double priceMultiplier;
  final String note;
  final int colorIndex;
  final bool builtIn;
  final bool hidden;

  const ModelSpec({
    required this.id,
    required this.name,
    required this.vendor,
    this.channelId = kDefaultChannelId,
    required this.cny,
    required this.usd,
    this.peakMultiplier = 2,
    this.offPeakMultiplier = 1,
    this.discount = 1,
    this.priceMultiplier = 1,
    this.note = '',
    this.colorIndex = 0,
    this.builtIn = false,
    this.hidden = false,
  });

  TokenPricing pricingFor(Currency currency) =>
      currency == Currency.cny ? cny : usd;

  TokenPricing pricingWithPeak(Currency currency, double peakShare) {
    final pricing = pricingFor(currency);
    final factor = 1 + (peakMultiplier - 1) * peakShare;
    return pricing.times(factor);
  }

  ModelSpec copyWith({
    String? id,
    String? name,
    String? vendor,
    String? channelId,
    TokenPricing? cny,
    TokenPricing? usd,
    double? peakMultiplier,
    double? offPeakMultiplier,
    double? discount,
    double? priceMultiplier,
    String? note,
    int? colorIndex,
    bool? builtIn,
    bool? hidden,
  }) =>
      ModelSpec(
        id: id ?? this.id,
        name: name ?? this.name,
        vendor: vendor ?? this.vendor,
        channelId: channelId ?? this.channelId,
        cny: cny ?? this.cny,
        usd: usd ?? this.usd,
        peakMultiplier: peakMultiplier ?? this.peakMultiplier,
        offPeakMultiplier:
            offPeakMultiplier ?? this.offPeakMultiplier,
        discount: discount ?? this.discount,
        priceMultiplier: priceMultiplier ?? this.priceMultiplier,
        note: note ?? this.note,
        colorIndex: colorIndex ?? this.colorIndex,
        builtIn: builtIn ?? this.builtIn,
        hidden: hidden ?? this.hidden,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'vendor': vendor,
        'channelId': channelId,
        'cny': cny.toJson(),
        'usd': usd.toJson(),
        'peakMultiplier': peakMultiplier,
        'offPeakMultiplier': offPeakMultiplier,
        'discount': discount,
        'priceMultiplier': priceMultiplier,
        'note': note,
        'colorIndex': colorIndex,
        'builtIn': builtIn,
        'hidden': hidden,
      };

  factory ModelSpec.fromJson(Map<String, dynamic> json) => ModelSpec(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '未命名模型').toString(),
        vendor: (json['vendor'] ?? '').toString(),
        channelId: (json['channelId'] ?? kDefaultChannelId).toString(),
        cny: TokenPricing.fromJson(
            (json['cny'] as Map?)?.cast<String, dynamic>() ?? const {}),
        usd: TokenPricing.fromJson(
            (json['usd'] as Map?)?.cast<String, dynamic>() ?? const {}),
        peakMultiplier: _asDouble(json['peakMultiplier'], fallback: 2),
        offPeakMultiplier: _asDouble(json['offPeakMultiplier'], fallback: 1),
        discount: _asDouble(json['discount'], fallback: 1),
        priceMultiplier: _asDouble(json['priceMultiplier'], fallback: 1),
        note: (json['note'] ?? '').toString(),
        colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
        builtIn: json['builtIn'] == true,
        hidden: json['hidden'] == true,
      );
}

double _asDouble(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
