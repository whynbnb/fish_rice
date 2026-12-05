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

  /// 短时缓存写入价，通常对应 5 分钟或 30 分钟 TTL。
  final double cacheWrite;

  /// 长时缓存写入价，通常对应 1 小时或 12 小时 TTL；为 0 时回退到 [cacheWrite]。
  final double cacheWriteLong;
  final double input;
  final double output;

  const TokenPricing({
    required this.cacheInput,
    this.cacheWrite = 0,
    this.cacheWriteLong = 0,
    required this.input,
    required this.output,
  });

  static const zero = TokenPricing(cacheInput: 0, input: 0, output: 0);

  TokenPricing times(double factor) => TokenPricing(
    cacheInput: cacheInput * factor,
    cacheWrite: cacheWrite * factor,
    cacheWriteLong: cacheWriteLong * factor,
    input: input * factor,
    output: output * factor,
  );

  /// 选择短时或长时缓存写入价，长时价缺失时回退到短时价。
  double writePrice({bool extended = false}) =>
      extended && cacheWriteLong > 0 ? cacheWriteLong : cacheWrite;

  Map<String, dynamic> toJson() => {
    'cacheInput': cacheInput,
    'cacheWrite': cacheWrite,
    'cacheWriteLong': cacheWriteLong,
    'input': input,
    'output': output,
  };

  factory TokenPricing.fromJson(Map<String, dynamic> json) => TokenPricing(
    cacheInput: _asDouble(json['cacheInput']),
    cacheWrite: _asDouble(json['cacheWrite']),
    cacheWriteLong: _asDouble(json['cacheWriteLong']),
    input: _asDouble(json['input']),
    output: _asDouble(json['output']),
  );

  bool get isZero =>
      cacheInput == 0 &&
      cacheWrite == 0 &&
      cacheWriteLong == 0 &&
      input == 0 &&
      output == 0;
}

/// 长上下文阶梯：单次请求输入达到 [threshold] 后，整条请求按倍率计价。
///
/// 例如 Grok 4.7 在 200K 输入以上把输入、缓存和输出全部翻倍；
/// GPT-6 在 272K 以上把输入翻倍、输出乘 1.5。
class LongContextTier {
  final double threshold;
  final double inputMultiplier;
  final double outputMultiplier;
  final double cacheMultiplier;

  const LongContextTier({
    required this.threshold,
    this.inputMultiplier = 1,
    this.outputMultiplier = 1,
    this.cacheMultiplier = 1,
  });

  bool get isActive =>
      threshold > 0 &&
      (inputMultiplier != 1 || outputMultiplier != 1 || cacheMultiplier != 1);

  bool matches(double inputTokens) => isActive && inputTokens >= threshold;

  TokenPricing apply(TokenPricing pricing) => TokenPricing(
    cacheInput: pricing.cacheInput * cacheMultiplier,
    cacheWrite: pricing.cacheWrite * cacheMultiplier,
    cacheWriteLong: pricing.cacheWriteLong * cacheMultiplier,
    input: pricing.input * inputMultiplier,
    output: pricing.output * outputMultiplier,
  );

  Map<String, dynamic> toJson() => {
    'threshold': threshold,
    'inputMultiplier': inputMultiplier,
    'outputMultiplier': outputMultiplier,
    'cacheMultiplier': cacheMultiplier,
  };

  factory LongContextTier.fromJson(Map<String, dynamic> json) =>
      LongContextTier(
        threshold: _asDouble(json['threshold']),
        inputMultiplier: _asDouble(json['inputMultiplier'], fallback: 1),
        outputMultiplier: _asDouble(json['outputMultiplier'], fallback: 1),
        cacheMultiplier: _asDouble(json['cacheMultiplier'], fallback: 1),
      );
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

  /// 模型倍率：1 为原价，0.8 表示八折，1.2 表示加价 20%，也支持 3/4 这类分数输入。
  final double priceMultiplier;

  /// 长上下文阶梯价；为 null 表示不区分上下文长度。
  final LongContextTier? longContextTier;

  /// OpenCode Go / Go Plus 的月度美元额度；为空时使用套餐默认额度。
  final double? goAllowance;
  final double? goPlusAllowance;

  /// 上下文窗口，单位 token；为空表示未知。
  final double? contextWindow;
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
    this.priceMultiplier = 1,
    this.longContextTier,
    this.goAllowance,
    this.goPlusAllowance,
    this.contextWindow,
    this.note = '',
    this.colorIndex = 0,
    this.builtIn = false,
    this.hidden = false,
  });

  /// 按币种和本次请求输入 token 数取价。
  ///
  /// 输入达到长上下文阈值时，整条请求都会使用阶梯价。
  TokenPricing pricingFor(Currency currency, {double inputTokens = 0}) {
    final base = currency == Currency.cny ? cny : usd;
    final tier = longContextTier;
    if (tier != null && tier.matches(inputTokens)) {
      return tier.apply(base);
    }
    return base;
  }

  bool usesLongContext(double inputTokens) =>
      longContextTier?.matches(inputTokens) ?? false;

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
    double? priceMultiplier,
    LongContextTier? longContextTier,
    bool clearLongContextTier = false,
    double? goAllowance,
    double? goPlusAllowance,
    double? contextWindow,
    bool clearAllowances = false,
    bool clearContextWindow = false,
    String? note,
    int? colorIndex,
    bool? builtIn,
    bool? hidden,
  }) => ModelSpec(
    id: id ?? this.id,
    name: name ?? this.name,
    vendor: vendor ?? this.vendor,
    channelId: channelId ?? this.channelId,
    cny: cny ?? this.cny,
    usd: usd ?? this.usd,
    peakMultiplier: peakMultiplier ?? this.peakMultiplier,
    offPeakMultiplier: offPeakMultiplier ?? this.offPeakMultiplier,
    priceMultiplier: priceMultiplier ?? this.priceMultiplier,
    longContextTier: clearLongContextTier
        ? null
        : (longContextTier ?? this.longContextTier),
    goAllowance: clearAllowances ? null : (goAllowance ?? this.goAllowance),
    goPlusAllowance: clearAllowances
        ? null
        : (goPlusAllowance ?? this.goPlusAllowance),
    contextWindow: clearContextWindow
        ? null
        : (contextWindow ?? this.contextWindow),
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
    'priceMultiplier': priceMultiplier,
    'longContextTier': longContextTier?.toJson(),
    'goAllowance': goAllowance,
    'goPlusAllowance': goPlusAllowance,
    'contextWindow': contextWindow,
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
      (json['cny'] as Map?)?.cast<String, dynamic>() ?? const {},
    ),
    usd: TokenPricing.fromJson(
      (json['usd'] as Map?)?.cast<String, dynamic>() ?? const {},
    ),
    peakMultiplier: _asDouble(json['peakMultiplier'], fallback: 2),
    offPeakMultiplier: _asDouble(json['offPeakMultiplier'], fallback: 1),
    // 旧数据把折扣和倍数分开保存，读取时合并成一个倍率。
    priceMultiplier:
        _asDouble(json['priceMultiplier'], fallback: 1) *
        _asDouble(json['discount'], fallback: 1),
    longContextTier: json['longContextTier'] is Map
        ? LongContextTier.fromJson(
            (json['longContextTier'] as Map).cast<String, dynamic>(),
          )
        : null,
    goAllowance: json['goAllowance'] is num
        ? (json['goAllowance'] as num).toDouble()
        : null,
    goPlusAllowance: json['goPlusAllowance'] is num
        ? (json['goPlusAllowance'] as num).toDouble()
        : null,
    contextWindow: json['contextWindow'] is num
        ? (json['contextWindow'] as num).toDouble()
        : null,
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
