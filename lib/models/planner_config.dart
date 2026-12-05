import '../models/model_spec.dart';

const String kBaseModelId = 'deepseek-v4.1-flash';
const String kDefaultProfileId = 'opencode-go';
const double kDefaultCacheHitRate = 0.9878;
const double kDefaultInputPerRequest = 65800;
const double kDefaultOutputPerRequest = 250;

enum MixMode {
  budgetShare,
  usageShare;

  String get label => this == MixMode.budgetShare ? '按预算分' : '按用量分';

  String get hint =>
      this == MixMode.budgetShare ? '把目标金额切分给每个模型' : '按 token 使用比例混搭，自动分摊费用';
}

/// 缓存写入 TTL：短时通常为 5 / 30 分钟，长时通常为 1 / 12 小时。
enum CacheTtl {
  standard,
  extended;

  String get label => this == CacheTtl.standard ? '短时' : '长时';

  String get hint =>
      this == CacheTtl.standard ? '5 分钟 / 30 分钟' : '1 小时 / 12 小时';
}

class MixEntry {
  final String modelId;
  final double weight;

  const MixEntry({required this.modelId, required this.weight});

  MixEntry copyWith({String? modelId, double? weight}) =>
      MixEntry(modelId: modelId ?? this.modelId, weight: weight ?? this.weight);

  Map<String, dynamic> toJson() => {'modelId': modelId, 'weight': weight};

  factory MixEntry.fromJson(Map<String, dynamic> json) => MixEntry(
    modelId: (json['modelId'] ?? '').toString(),
    weight: (json['weight'] as num?)?.toDouble() ?? 0,
  );
}

class PlannerConfig {
  final String profileId;
  final double budget;
  final Currency currency;
  final double cacheHitRate;
  final double cacheWriteShare;
  final double inputPerRequest;
  final double outputPerRequest;
  final double peakShare;
  final double offPeakShare;
  final int periodDays;
  final MixMode mixMode;
  final CacheTtl cacheTtl;
  final List<MixEntry> mix;

  const PlannerConfig({
    this.profileId = kDefaultProfileId,
    this.budget = 0,
    this.currency = Currency.usd,
    this.cacheHitRate = kDefaultCacheHitRate,
    this.cacheWriteShare = 0,
    this.inputPerRequest = kDefaultInputPerRequest,
    this.outputPerRequest = kDefaultOutputPerRequest,
    this.peakShare = 0,
    this.offPeakShare = 0,
    this.periodDays = 30,
    this.mixMode = MixMode.budgetShare,
    this.cacheTtl = CacheTtl.standard,
    this.mix = const [],
  });

  PlannerConfig copyWith({
    String? profileId,
    double? budget,
    Currency? currency,
    double? cacheHitRate,
    double? cacheWriteShare,
    double? inputPerRequest,
    double? outputPerRequest,
    double? peakShare,
    double? offPeakShare,
    int? periodDays,
    MixMode? mixMode,
    CacheTtl? cacheTtl,
    List<MixEntry>? mix,
  }) => PlannerConfig(
    profileId: profileId ?? this.profileId,
    budget: budget ?? this.budget,
    currency: currency ?? this.currency,
    cacheHitRate: cacheHitRate ?? this.cacheHitRate,
    cacheWriteShare: cacheWriteShare ?? this.cacheWriteShare,
    inputPerRequest: inputPerRequest ?? this.inputPerRequest,
    outputPerRequest: outputPerRequest ?? this.outputPerRequest,
    peakShare: peakShare ?? this.peakShare,
    offPeakShare: offPeakShare ?? this.offPeakShare,
    periodDays: periodDays ?? this.periodDays,
    mixMode: mixMode ?? this.mixMode,
    cacheTtl: cacheTtl ?? this.cacheTtl,
    mix: mix ?? this.mix,
  );

  Map<String, dynamic> toJson() => {
    'profileId': profileId,
    'budget': budget,
    'currency': currency.name,
    'cacheHitRate': cacheHitRate,
    'cacheWriteShare': cacheWriteShare,
    'inputPerRequest': inputPerRequest,
    'outputPerRequest': outputPerRequest,
    'peakShare': peakShare,
    'offPeakShare': offPeakShare,
    'periodDays': periodDays,
    'mixMode': mixMode.name,
    'cacheTtl': cacheTtl.name,
    'mix': [for (final entry in mix) entry.toJson()],
  };

  factory PlannerConfig.fromJson(Map<String, dynamic> json) {
    final rawMix = (json['mix'] as List?) ?? const [];
    final mix = <MixEntry>[];
    for (final item in rawMix) {
      if (item is Map) {
        final entry = MixEntry.fromJson(item.cast<String, dynamic>());
        if (entry.modelId.isNotEmpty) mix.add(entry);
      }
    }
    return PlannerConfig(
      profileId: (json['profileId'] ?? 'custom').toString(),
      budget: _asDouble(json['budget'], 0),
      currency: Currency.fromName(json['currency'] as String?),
      cacheHitRate: _asDouble(
        json['cacheHitRate'],
        kDefaultCacheHitRate,
      ).clamp(0, 1),
      cacheWriteShare: _asDouble(json['cacheWriteShare'], 0).clamp(0, 1),
      inputPerRequest: _asDouble(
        json['inputPerRequest'],
        kDefaultInputPerRequest,
      ),
      outputPerRequest: _asDouble(
        json['outputPerRequest'],
        kDefaultOutputPerRequest,
      ),
      peakShare: _asDouble(json['peakShare'], 0).clamp(0, 1),
      offPeakShare: _asDouble(json['offPeakShare'], 0).clamp(0, 1),
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 30,
      mixMode: MixMode.values.firstWhere(
        (m) => m.name == json['mixMode'],
        orElse: () => MixMode.budgetShare,
      ),
      cacheTtl: CacheTtl.values.firstWhere(
        (ttl) => ttl.name == json['cacheTtl'],
        orElse: () => CacheTtl.standard,
      ),
      mix: mix,
    );
  }
}

double _asDouble(Object? value, double fallback) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
