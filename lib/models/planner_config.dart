import '../models/model_spec.dart';

const String kBaseModelId = 'deepseek-v4.1-flash';

enum MixMode {
  budgetShare,
  usageShare;

  String get label =>
      this == MixMode.budgetShare ? '按预算分' : '按用量分';

  String get hint => this == MixMode.budgetShare
      ? '把目标金额切分给每个模型'
      : '按 token 使用比例混搭，自动分摊费用';
}

class MixEntry {
  final String modelId;
  final double weight;

  const MixEntry({required this.modelId, required this.weight});

  MixEntry copyWith({String? modelId, double? weight}) => MixEntry(
        modelId: modelId ?? this.modelId,
        weight: weight ?? this.weight,
      );

  Map<String, dynamic> toJson() => {
        'modelId': modelId,
        'weight': weight,
      };

  factory MixEntry.fromJson(Map<String, dynamic> json) => MixEntry(
        modelId: (json['modelId'] ?? '').toString(),
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
      );
}

class PlannerConfig {
  final double budget;
  final Currency currency;
  final double cacheHitRate;
  final double inputPerRequest;
  final double outputPerRequest;
  final double peakShare;
  final int periodDays;
  final MixMode mixMode;
  final List<MixEntry> mix;

  const PlannerConfig({
    this.budget = 100,
    this.currency = Currency.usd,
    this.cacheHitRate = 0.6,
    this.inputPerRequest = 20000,
    this.outputPerRequest = 2000,
    this.peakShare = 0,
    this.periodDays = 30,
    this.mixMode = MixMode.budgetShare,
    this.mix = const [
      MixEntry(modelId: kBaseModelId, weight: 0.7),
      MixEntry(modelId: 'glm-2x', weight: 0.3),
    ],
  });

  PlannerConfig copyWith({
    double? budget,
    Currency? currency,
    double? cacheHitRate,
    double? inputPerRequest,
    double? outputPerRequest,
    double? peakShare,
    int? periodDays,
    MixMode? mixMode,
    List<MixEntry>? mix,
  }) =>
      PlannerConfig(
        budget: budget ?? this.budget,
        currency: currency ?? this.currency,
        cacheHitRate: cacheHitRate ?? this.cacheHitRate,
        inputPerRequest: inputPerRequest ?? this.inputPerRequest,
        outputPerRequest: outputPerRequest ?? this.outputPerRequest,
        peakShare: peakShare ?? this.peakShare,
        periodDays: periodDays ?? this.periodDays,
        mixMode: mixMode ?? this.mixMode,
        mix: mix ?? this.mix,
      );

  Map<String, dynamic> toJson() => {
        'budget': budget,
        'currency': currency.name,
        'cacheHitRate': cacheHitRate,
        'inputPerRequest': inputPerRequest,
        'outputPerRequest': outputPerRequest,
        'peakShare': peakShare,
        'periodDays': periodDays,
        'mixMode': mixMode.name,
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
      budget: _asDouble(json['budget'], 100),
      currency: Currency.fromName(json['currency'] as String?),
      cacheHitRate: _asDouble(json['cacheHitRate'], 0.6).clamp(0, 1),
      inputPerRequest: _asDouble(json['inputPerRequest'], 20000),
      outputPerRequest: _asDouble(json['outputPerRequest'], 2000),
      peakShare: _asDouble(json['peakShare'], 0).clamp(0, 1),
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 30,
      mixMode: MixMode.values.firstWhere(
        (m) => m.name == json['mixMode'],
        orElse: () => MixMode.budgetShare,
      ),
      mix: mix.isEmpty
          ? const [
              MixEntry(modelId: kBaseModelId, weight: 0.7),
              MixEntry(modelId: 'glm-2x', weight: 0.3),
            ]
          : mix,
    );
  }
}

double _asDouble(Object? value, double fallback) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
