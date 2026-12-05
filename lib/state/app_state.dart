import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/call_profiles.dart';
import '../data/default_models.dart';
import '../logic/calculator.dart';
import '../models/channel.dart';
import '../models/exchange_rule.dart';
import '../models/model_spec.dart';
import '../models/plan_config.dart';
import '../models/planner_config.dart';
import '../models/saved_plan.dart';
import '../services/app_store.dart';

/// 内置模型库的数据版本。升级后会在启动时合并一次新数据。
const int kCatalogVersion = 6;

/// v5 曾把 DeepSeek 的谷时倍率误写成 0.5×（峰时 2×，实际变成 4 倍差）。
/// 升级到 v6 时只修正这两个内置模型的旧值，用户改过的其他倍率保持不动。
const Set<String> _v5BadOffPeakIds = {'deepseek-v4.1-flash', 'deepseek-v4-pro'};

class AppState extends ChangeNotifier {
  AppState(this._store);

  final AppStore _store;

  ThemeMode themeMode = ThemeMode.system;
  List<ModelSpec> models = defaultModelCopy();
  List<Channel> channels = defaultChannelCopy();
  List<SavedPlan> scenarios = [];
  PlannerConfig config = const PlannerConfig();
  ExchangeRule exchange = const ExchangeRule();
  PlanConfig planConfig = const PlanConfig();
  int _revision = 0;
  PlanResult? _planCache;
  int _planRevision = -1;
  TokenRange? _rangeCache;
  int _rangeRevision = -1;
  Map<String, PlanResult>? _compareCache;
  int _compareRevision = -1;
  Map<String, PlanResult>? _scenarioCache;
  int _scenarioRevision = -1;
  Timer? _persistTimer;

  List<ModelSpec> get visibleModels => [
    for (final model in models)
      if (!model.hidden) model,
  ];

  int get hiddenCount => models.where((model) => model.hidden).length;

  PlanResult get plan {
    if (_planRevision != _revision || _planCache == null) {
      _planCache = computePlan(
        config: config,
        models: visibleModels,
        allModels: models,
      );
      _planRevision = _revision;
    }
    return _planCache!;
  }

  /// 结果卡片使用的缓存率 ± 区间，按状态版本缓存。
  TokenRange get planTokenRange {
    if (_rangeRevision != _revision || _rangeCache == null) {
      _rangeCache = tokenRange(
        config: config,
        models: visibleModels,
        allModels: models,
      );
      _rangeRevision = _revision;
    }
    return _rangeCache!;
  }

  /// 单模型全预算对比结果，按状态版本缓存。
  Map<String, PlanResult> get comparisonPlans {
    if (_compareRevision != _revision || _compareCache == null) {
      final results = <String, PlanResult>{};
      for (final model in visibleModels) {
        results[model.id] = computePlan(
          config: config.copyWith(
            mix: [MixEntry(modelId: model.id, weight: 1)],
            mixMode: MixMode.budgetShare,
          ),
          models: visibleModels,
          allModels: models,
        );
      }
      _compareCache = results;
      _compareRevision = _revision;
    }
    return _compareCache!;
  }

  /// 已保存方案的并排结果，按状态版本缓存。
  Map<String, PlanResult> get scenarioPlans {
    if (_scenarioRevision != _revision || _scenarioCache == null) {
      _scenarioCache = {
        for (final scenario in scenarios) scenario.id: scenarioPlan(scenario),
      };
      _scenarioRevision = _revision;
    }
    return _scenarioCache!;
  }

  Currency get currency => config.currency;

  void load() {
    try {
      _loadUnsafe();
    } catch (_) {
      // 本地数据损坏或字段类型异常时回退到默认状态，避免启动崩溃。
      _resetInMemory();
    }
    _revision++;
    // 把合并后的模型库或回退后的默认状态立即写回，
    // 避免下次启动重复合并，也覆盖掉损坏的本地数据。
    _persist();
    notifyListeners();
  }

  void _loadUnsafe() {
    final data = _store.decode(_store.read());
    var catalogVersion = 1;
    if (data != null) {
      catalogVersion = (data['catalogVersion'] as num?)?.toInt() ?? 1;
      themeMode = _themeFromName(data['theme'] as String?);
      final rawExchange = data['exchange'];
      if (rawExchange is Map) {
        exchange = ExchangeRule.fromJson(rawExchange.cast<String, dynamic>());
      }
      final rawPlan = data['plan'];
      if (rawPlan is Map) {
        planConfig = PlanConfig.fromJson(rawPlan.cast<String, dynamic>());
      }
      final rawModels = data['models'];
      if (rawModels is List) {
        models = [
          for (final item in rawModels)
            if (item is Map) ModelSpec.fromJson(item.cast<String, dynamic>()),
        ];
      }
      final rawChannels = data['channels'];
      if (rawChannels is List && rawChannels.isNotEmpty) {
        channels = [
          for (final item in rawChannels)
            if (item is Map) Channel.fromJson(item.cast<String, dynamic>()),
        ];
      }
      if (!channels.any((channel) => channel.id == kDefaultChannelId)) {
        channels = [kDefaultChannels.first, ...channels];
      }
      final rawScenarios = data['scenarios'];
      if (rawScenarios is List) {
        scenarios = [
          for (final item in rawScenarios)
            if (item is Map) SavedPlan.fromJson(item.cast<String, dynamic>()),
        ];
      }
      final rawConfig = data['config'];
      if (rawConfig is Map) {
        config = PlannerConfig.fromJson(rawConfig.cast<String, dynamic>());
      }
    }
    if (catalogVersion < kCatalogVersion) {
      _mergeCatalog(fromVersion: catalogVersion);
    }
    final knownIds = {for (final model in models) model.id};
    config = config.copyWith(
      mix: [
        for (final entry in config.mix)
          if (knownIds.contains(entry.modelId)) entry,
      ],
    );
    if (config.profileId == kCustomProfileId &&
        config.inputPerRequest <= 0 &&
        config.outputPerRequest <= 0) {
      config = config.copyWith(
        profileId: kDefaultProfileId,
        cacheHitRate: kDefaultCacheHitRate,
        inputPerRequest: kDefaultInputPerRequest,
        outputPerRequest: kDefaultOutputPerRequest,
      );
    }
  }

  void _resetInMemory() {
    themeMode = ThemeMode.system;
    models = defaultModelCopy();
    channels = defaultChannelCopy();
    scenarios = [];
    config = const PlannerConfig();
    exchange = const ExchangeRule();
    planConfig = const PlanConfig();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _changed();
  }

  void setCurrency(Currency currency) {
    if (config.currency == currency) return;
    config = config.copyWith(currency: currency);
    _changed();
  }

  void setPlanTier(PlanTier tier) {
    if (tier == planConfig.tier) return;
    final next = switch (tier) {
      PlanTier.go => planConfig.copyWith(
        tier: tier,
        price: PlanConfig.go.price,
        allowance: PlanConfig.go.allowance,
      ),
      PlanTier.goPlus => planConfig.copyWith(
        tier: tier,
        price: PlanConfig.goPlus.price,
        allowance: PlanConfig.goPlus.allowance,
      ),
      PlanTier.custom => planConfig.copyWith(tier: tier),
    };
    planConfig = next;
    _changed();
  }

  void setPlanPrice(double value) {
    planConfig = planConfig.copyWith(price: value < 0 ? 0 : value);
    _changed();
  }

  void setPlanAllowance(double value) {
    planConfig = planConfig.copyWith(allowance: value < 0 ? 0 : value);
    _changed();
  }

  void setPlanDailyTasks(double value) {
    planConfig = planConfig.copyWith(dailyTasks: value < 0 ? 0 : value);
    _changed();
  }

  void setPlanDailyWindows(double value) {
    planConfig = planConfig.copyWith(dailyWindows: value.round().clamp(1, 24));
    _changed();
  }

  void setPlanOverflowToPayg(bool value) {
    planConfig = planConfig.copyWith(overflowToPayg: value);
    _changed();
  }

  void setBudget(double value) {
    config = config.copyWith(budget: value < 0 ? 0 : value);
    _changed();
  }

  void applyCallProfile(String id) {
    final profile = callProfileById(id);
    if (profile == null) return;
    config = config.copyWith(
      profileId: id,
      cacheHitRate: profile.cacheHitRate,
      cacheWriteShare: profile.cacheWriteShare,
      inputPerRequest: profile.inputPerRequest,
      outputPerRequest: profile.outputPerRequest,
      peakShare: profile.peakShare,
      offPeakShare: 0,
    );
    _changed();
  }

  void markCustomProfile() {
    if (config.profileId == kCustomProfileId) return;
    config = config.copyWith(profileId: kCustomProfileId);
    _changed();
  }

  void setCacheHitRate(double value) {
    config = config.copyWith(
      profileId: kCustomProfileId,
      cacheHitRate: value.clamp(0.0, 1.0),
    );
    _changed();
  }

  void setCacheWriteShare(double value) {
    config = config.copyWith(
      profileId: kCustomProfileId,
      cacheWriteShare: value.clamp(0.0, 1.0),
    );
    _changed();
  }

  void setCacheTtl(CacheTtl ttl) {
    if (config.cacheTtl == ttl) return;
    config = config.copyWith(cacheTtl: ttl);
    _changed();
  }

  void setCacheCurveEnabled(bool enabled) {
    config = config.copyWith(cacheCurveEnabled: enabled);
    _changed();
  }

  void setFirstTurnCacheHitRate(double value) {
    config = config.copyWith(firstTurnCacheHitRate: value.clamp(0.0, 1.0));
    _changed();
  }

  void setSteadyCacheHitRate(double value) {
    config = config.copyWith(steadyCacheHitRate: value.clamp(0.0, 1.0));
    _changed();
  }

  void setCacheRampTurns(double value) {
    config = config.copyWith(cacheRampTurns: value.round().clamp(1, 1000));
    _changed();
  }

  void setCalcMode(CalcMode mode) {
    if (config.calcMode == mode) return;
    config = config.copyWith(calcMode: mode);
    _changed();
  }

  void setTurnsPerTask(double value) {
    final turns = value.round().clamp(1, 1000);
    config = config.copyWith(
      turnsPerTask: turns,
      compactionTurn: config.compactionTurn.clamp(1, turns),
    );
    _changed();
  }

  void setContextGrowthPerTurn(double value) {
    config = config.copyWith(contextGrowthPerTurn: value < 0 ? 0 : value);
    _changed();
  }

  void setCompactionEnabled(bool enabled) {
    config = config.copyWith(compactionEnabled: enabled);
    _changed();
  }

  void setCompactionTurn(double value) {
    config = config.copyWith(
      compactionTurn: value.round().clamp(1, config.turnsPerTask),
    );
    _changed();
  }

  void setCompactedContextTokens(double value) {
    config = config.copyWith(compactedContextTokens: value < 1 ? 1 : value);
    _changed();
  }

  void setReasoningTokensPerTurn(double value) {
    config = config.copyWith(reasoningTokensPerTurn: value < 0 ? 0 : value);
    _changed();
  }

  void setInputPerRequest(double value) {
    config = config.copyWith(
      profileId: kCustomProfileId,
      inputPerRequest: value < 1 ? 1 : value,
    );
    _changed();
  }

  void setInputMode(InputMode mode) {
    if (config.inputMode == mode) return;
    config = config.copyWith(inputMode: mode, profileId: kCustomProfileId);
    _changed();
  }

  /// 按「新鲜输入」设置，保留当前缓存读取 token 不变。
  void setFreshInputTokens(double value) {
    final fresh = value < 0 ? 0.0 : value;
    final cacheRead = config.inputPerRequest * config.cacheHitRate;
    final total = fresh + cacheRead;
    final safeTotal = total < 1 ? 1.0 : total;
    config = config.copyWith(
      profileId: kCustomProfileId,
      inputPerRequest: safeTotal,
      cacheHitRate: cacheRead <= 0
          ? 0
          : (cacheRead / safeTotal).clamp(0.0, 1.0),
    );
    _changed();
  }

  /// 按「缓存读取」设置，保留当前新鲜输入 token 不变。
  void setCacheReadTokens(double value) {
    final cacheRead = value < 0 ? 0.0 : value;
    final fresh = config.inputPerRequest * (1 - config.cacheHitRate);
    final total = fresh + cacheRead;
    final safeTotal = total < 1 ? 1.0 : total;
    config = config.copyWith(
      profileId: kCustomProfileId,
      inputPerRequest: safeTotal,
      cacheHitRate: cacheRead <= 0
          ? 0
          : (cacheRead / safeTotal).clamp(0.0, 1.0),
    );
    _changed();
  }

  void setOutputPerRequest(double value) {
    config = config.copyWith(
      profileId: kCustomProfileId,
      outputPerRequest: value < 0 ? 0 : value,
    );
    _changed();
  }

  void setPeakShare(double value) {
    final maxPeak = (1 - config.offPeakShare).clamp(0.0, 1.0);
    config = config.copyWith(
      profileId: kCustomProfileId,
      peakShare: value.clamp(0.0, maxPeak),
    );
    _changed();
  }

  void setOffPeakShare(double value) {
    final maxOffPeak = (1 - config.peakShare).clamp(0.0, 1.0);
    config = config.copyWith(
      profileId: kCustomProfileId,
      offPeakShare: value.clamp(0.0, maxOffPeak),
    );
    _changed();
  }

  void setPeriodDays(int days) {
    config = config.copyWith(periodDays: days);
    _changed();
  }

  void setMixMode(MixMode mode) {
    config = config.copyWith(mixMode: mode);
    _changed();
  }

  void setMixWeight(String modelId, double weight) {
    final next = [
      for (final entry in config.mix)
        if (entry.modelId == modelId)
          entry.copyWith(weight: weight.clamp(0.0, 1.0))
        else
          entry,
    ];
    config = config.copyWith(mix: next);
    _changed();
  }

  void addMixModel(String modelId) {
    if (config.mix.any((entry) => entry.modelId == modelId)) return;
    config = config.copyWith(
      mix: [
        ...config.mix,
        MixEntry(modelId: modelId, weight: 0.3),
      ],
    );
    _changed();
  }

  void removeMixModel(String modelId) {
    final next = [
      for (final entry in config.mix)
        if (entry.modelId != modelId) entry,
    ];
    if (next.length == config.mix.length) return;
    config = config.copyWith(mix: next);
    _changed();
  }

  String defaultScenarioName() {
    final cache = (config.cacheHitRate * 100).round();
    final mix = config.mix;
    String mixLabel;
    if (mix.isEmpty) {
      mixLabel = '空混搭';
    } else if (mix.length == 1) {
      mixLabel = '单模型';
    } else {
      final weights = [
        for (final entry in mix) (entry.weight * 100).round().clamp(1, 1000),
      ];
      final divisor = weights.reduce(_gcd);
      mixLabel = weights.map((weight) => weight ~/ divisor).join(':');
    }
    return '缓存 $cache% · $mixLabel';
  }

  String saveCurrentScenario() {
    final base = defaultScenarioName();
    var name = base;
    var index = 2;
    while (scenarios.any((scenario) => scenario.name == name)) {
      name = '$base ($index)';
      index++;
    }
    scenarios = [
      SavedPlan(
        id: 'plan-${DateTime.now().microsecondsSinceEpoch}',
        name: name,
        config: config,
        models: models,
        createdAt: DateTime.now(),
      ),
      ...scenarios,
    ];
    _changed();
    return name;
  }

  void removeScenario(String id) {
    scenarios = [
      for (final scenario in scenarios)
        if (scenario.id != id) scenario,
    ];
    _changed();
  }

  void renameScenario(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    scenarios = [
      for (final scenario in scenarios)
        if (scenario.id == id) scenario.copyWith(name: trimmed) else scenario,
    ];
    _changed();
  }

  PlanResult scenarioPlan(SavedPlan scenario) {
    final snapshot = scenario.models.isEmpty ? models : scenario.models;
    final visible = [
      for (final model in snapshot)
        if (!model.hidden) model,
    ];
    return computePlan(
      config: scenario.config,
      models: visible,
      allModels: snapshot,
    );
  }

  void applyScenario(String id) {
    final index = scenarios.indexWhere((scenario) => scenario.id == id);
    if (index < 0) return;
    final visibleIds = {for (final model in visibleModels) model.id};
    final saved = scenarios[index].config;
    config = saved.copyWith(
      mix: [
        for (final entry in saved.mix)
          if (visibleIds.contains(entry.modelId)) entry,
      ],
    );
    _changed();
  }

  Channel? channelById(String id) {
    for (final channel in channels) {
      if (channel.id == id) return channel;
    }
    return null;
  }

  String channelName(String id) => channelById(id)?.name ?? id;

  void addChannel(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (channels.any((channel) => channel.name == trimmed)) return;
    final id = 'channel-${DateTime.now().microsecondsSinceEpoch}';
    channels = [...channels, Channel(id: id, name: trimmed)];
    _changed();
  }

  void renameChannel(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    channels = [
      for (final channel in channels)
        if (channel.id == id) channel.copyWith(name: trimmed) else channel,
    ];
    _changed();
  }

  void removeChannel(String id) {
    if (id == kDefaultChannelId) return;
    channels = [
      for (final channel in channels)
        if (channel.id != id) channel,
    ];
    models = [
      for (final model in models)
        if (model.channelId == id)
          model.copyWith(channelId: kDefaultChannelId)
        else
          model,
    ];
    _changed();
  }

  ModelSpec? modelById(String id) {
    for (final model in models) {
      if (model.id == id) return model;
    }
    return null;
  }

  void saveModel(ModelSpec model) {
    var nextModel = model;
    if (model.cny.isZero && !model.usd.isZero) {
      nextModel = model.copyWith(cny: exchange.convertPricing(model.usd));
    }
    final index = models.indexWhere((item) => item.id == nextModel.id);
    if (index >= 0) {
      final next = [...models];
      next[index] = nextModel;
      models = next;
    } else {
      models = [...models, nextModel];
    }
    _changed();
  }

  void removeModel(String id) {
    models = [
      for (final model in models)
        if (model.id != id) model,
    ];
    final nextMix = [
      for (final entry in config.mix)
        if (entry.modelId != id) entry,
    ];
    if (nextMix.length != config.mix.length) {
      config = config.copyWith(mix: nextMix);
    }
    _changed();
  }

  void toggleModelVisibility(String id) {
    final index = models.indexWhere((model) => model.id == id);
    if (index < 0) return;
    final model = models[index];
    final next = [...models];
    next[index] = model.copyWith(hidden: !model.hidden);
    models = next;
    if (!model.hidden) {
      config = config.copyWith(
        mix: [
          for (final entry in config.mix)
            if (entry.modelId != id) entry,
        ],
      );
    }
    _changed();
  }

  String nextCustomId() {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return 'custom-$stamp';
  }

  int nextColorIndex() {
    if (models.isEmpty) return 0;
    return models.map((m) => m.colorIndex).reduce((a, b) => a > b ? a : b) + 1;
  }

  void resetCatalog() {
    models = [
      for (final model in defaultModelCopy())
        model.copyWith(cny: exchange.convertPricing(model.usd)),
    ];
    channels = defaultChannelCopy();
    config = config.copyWith(mix: const []);
    _changed();
  }

  void setExchangeRate(double rate) {
    final next = rate.isFinite ? rate.clamp(0.1, 100.0) : exchange.rate;
    if (next == exchange.rate) return;
    exchange = exchange.copyWith(rate: next);
    _changed();
  }

  void setExchangeDecimals(int decimals) {
    final next = decimals.clamp(0, 4);
    if (next == exchange.decimals) return;
    exchange = exchange.copyWith(decimals: next);
    _changed();
  }

  /// 按当前汇率规则重算所有模型的人民币价格。
  int applyExchangeToModels() {
    models = [
      for (final model in models)
        model.copyWith(cny: exchange.convertPricing(model.usd)),
    ];
    _changed();
    return models.length;
  }

  /// 把新模型库合并进来：
  /// 名称、基础价格与长上下文阶梯跟随最新数据；
  /// 用户可编辑的倍率、隐藏、渠道、套餐额度、上下文窗口和备注保留。
  /// 人民币价统一按当前汇率规则换算，避免升级后回落到快照里的 6.7 锚点。
  void _mergeCatalog({required int fromVersion}) {
    final previous = {for (final model in models) model.id: model};
    final merged = <ModelSpec>[];
    for (final preset in kDefaultModels) {
      final old = previous[preset.id];
      final base = preset.copyWith(cny: exchange.convertPricing(preset.usd));
      if (old == null) {
        merged.add(base);
        continue;
      }
      // v5 写入的 0.5× 是错误默认值，升级时回到基准价 1×。
      final resetBadOffPeak =
          fromVersion == 5 &&
          _v5BadOffPeakIds.contains(preset.id) &&
          old.offPeakMultiplier == 0.5;
      merged.add(
        ModelSpec(
          id: base.id,
          name: base.name,
          vendor: base.vendor,
          channelId: old.channelId,
          cny: base.cny,
          usd: base.usd,
          peakMultiplier: base.peakMultiplier,
          // 旧数据默认谷时倍数为 1；如果用户没有改过，就让新快照的
          // 谷时价格生效，改过的值继续保留。
          offPeakMultiplier: resetBadOffPeak || old.offPeakMultiplier == 1
              ? base.offPeakMultiplier
              : old.offPeakMultiplier,
          priceMultiplier: old.priceMultiplier,
          longContextTier: base.longContextTier,
          goAllowance: old.goAllowance,
          goPlusAllowance: old.goPlusAllowance,
          contextWindow: old.contextWindow,
          note: old.note,
          colorIndex: base.colorIndex,
          builtIn: true,
          hidden: old.hidden,
        ),
      );
    }
    for (final old in models) {
      if (!old.builtIn) merged.add(old);
    }
    models = [
      for (final model in merged)
        if (model.cny.isZero && !model.usd.isZero)
          model.copyWith(cny: exchange.convertPricing(model.usd))
        else
          model,
    ];
  }

  void resetAll() {
    _resetInMemory();
    _changed();
  }

  void _changed() {
    _revision++;
    notifyListeners();
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 80), _persist);
  }

  /// 立即落盘，用于应用暂停/退出和测试。
  Future<void> flushPersistence() async {
    _persistTimer?.cancel();
    _persistTimer = null;
    await _store.write(_store.encode(_data()));
  }

  void _persist() {
    _persistTimer?.cancel();
    _persistTimer = null;
    _store.write(_store.encode(_data()));
  }

  Map<String, dynamic> _data() => {
    'version': 1,
    'catalogVersion': kCatalogVersion,
    'theme': themeMode.name,
    'exchange': exchange.toJson(),
    'plan': planConfig.toJson(),
    'config': config.toJson(),
    'channels': [for (final channel in channels) channel.toJson()],
    'scenarios': [for (final scenario in scenarios) scenario.toJson()],
    'models': [for (final model in models) model.toJson()],
  };

  @override
  void dispose() {
    _persistTimer?.cancel();
    super.dispose();
  }

  int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  ThemeMode _themeFromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
