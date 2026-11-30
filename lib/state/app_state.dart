import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../data/default_models.dart';
import '../logic/calculator.dart';
import '../models/channel.dart';
import '../models/model_spec.dart';
import '../models/planner_config.dart';
import '../services/app_store.dart';

class AppState extends ChangeNotifier {
  AppState(this._store);

  final AppStore _store;

  ThemeMode themeMode = ThemeMode.system;
  List<ModelSpec> models = defaultModelCopy();
  List<Channel> channels = defaultChannelCopy();
  PlannerConfig config = const PlannerConfig();
  bool loaded = false;

  List<ModelSpec> get visibleModels => [
        for (final model in models)
          if (!model.hidden) model,
      ];

  int get hiddenCount => models.where((model) => model.hidden).length;

  PlanResult get plan => computePlan(config: config, models: visibleModels);

  Currency get currency => config.currency;

  void load() {
    final data = _store.decode(_store.read());
    if (data != null) {
      themeMode = _themeFromName(data['theme'] as String?);
      final rawModels = data['models'];
      if (rawModels is List && rawModels.isNotEmpty) {
        models = [
          for (final item in rawModels)
            if (item is Map)
              ModelSpec.fromJson(item.cast<String, dynamic>()),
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
      final rawConfig = data['config'];
      if (rawConfig is Map) {
        config = PlannerConfig.fromJson(rawConfig.cast<String, dynamic>());
      }
    }
    loaded = true;
    notifyListeners();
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

  void setBudget(double value) {
    config = config.copyWith(budget: value < 0 ? 0 : value);
    _changed();
  }

  void setCacheHitRate(double value) {
    config = config.copyWith(cacheHitRate: value.clamp(0.0, 1.0));
    _changed();
  }

  void setCacheWriteShare(double value) {
    config = config.copyWith(cacheWriteShare: value.clamp(0.0, 1.0));
    _changed();
  }

  void setInputPerRequest(double value) {
    config = config.copyWith(inputPerRequest: value < 1 ? 1 : value);
    _changed();
  }

  void setOutputPerRequest(double value) {
    config = config.copyWith(outputPerRequest: value < 0 ? 0 : value);
    _changed();
  }

  void setPeakShare(double value) {
    config = config.copyWith(peakShare: value.clamp(0.0, 1.0));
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
    if (next.isEmpty) return;
    config = config.copyWith(mix: next);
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
    final index = models.indexWhere((item) => item.id == model.id);
    if (index >= 0) {
      final next = [...models];
      next[index] = model;
      models = next;
    } else {
      models = [...models, model];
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
    models = defaultModelCopy();
    channels = defaultChannelCopy();
    config = config.copyWith(mix: const []);
    _changed();
  }

  void resetAll() {
    themeMode = ThemeMode.system;
    models = defaultModelCopy();
    channels = defaultChannelCopy();
    config = const PlannerConfig();
    _changed();
  }

  String describeBudget() {
    return formatMoney(config.budget, config.currency);
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  void _persist() {
    final data = {
      'version': 1,
      'theme': themeMode.name,
      'config': config.toJson(),
      'channels': [for (final channel in channels) channel.toJson()],
      'models': [for (final model in models) model.toJson()],
    };
    _store.write(_store.encode(data));
  }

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
