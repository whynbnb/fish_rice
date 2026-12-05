/// OpenCode Go 系列套餐。
///
/// Go 与 Go Plus 都是「固定月费 + 每模型月度美元额度」，
/// 5 小时窗口最多使用月度的 20%，每周 50%，每月 100%。
enum PlanTier {
  go,
  goPlus,
  custom;

  String get label => switch (this) {
    PlanTier.go => 'Go',
    PlanTier.goPlus => 'Go Plus',
    PlanTier.custom => '自定义',
  };

  String get priceLabel => switch (this) {
    PlanTier.go => r'$10 / 月',
    PlanTier.goPlus => r'$40 / 月',
    PlanTier.custom => '自定义',
  };
}

class PlanConfig {
  final PlanTier tier;

  /// 月费，美元。
  final double price;

  /// 没有模型专属额度时使用的月度额度，美元。
  final double allowance;

  const PlanConfig({
    this.tier = PlanTier.go,
    this.price = 10,
    this.allowance = 60,
  });

  static const go = PlanConfig(tier: PlanTier.go, price: 10, allowance: 60);

  static const goPlus = PlanConfig(
    tier: PlanTier.goPlus,
    price: 40,
    allowance: 180,
  );

  static const double fiveHourShare = 0.2;
  static const double weeklyShare = 0.5;
  static const double monthlyShare = 1.0;

  /// 额度 ÷ 月费，例如 6 表示花 $10 得到 $60 的按量价值。
  double get valueMultiplier => price <= 0 ? 0 : allowance / price;

  PlanConfig copyWith({PlanTier? tier, double? price, double? allowance}) =>
      PlanConfig(
        tier: tier ?? this.tier,
        price: price ?? this.price,
        allowance: allowance ?? this.allowance,
      );

  Map<String, dynamic> toJson() => {
    'tier': tier.name,
    'price': price,
    'allowance': allowance,
  };

  factory PlanConfig.fromJson(Map<String, dynamic> json) => PlanConfig(
    tier: PlanTier.values.firstWhere(
      (tier) => tier.name == json['tier'],
      orElse: () => PlanTier.go,
    ),
    price: _asDouble(json['price'], 10).clamp(0, 1e6),
    allowance: _asDouble(json['allowance'], 60).clamp(0, 1e6),
  );
}

double _asDouble(Object? value, double fallback) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
