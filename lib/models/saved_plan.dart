import 'model_spec.dart';
import 'planner_config.dart';

class SavedPlan {
  final String id;
  final String name;
  final PlannerConfig config;

  /// 保存方案时的模型价格快照，保证后续改价不会改变历史对比结果。
  /// 旧数据为空时回退到当前模型库。
  final List<ModelSpec> models;
  final DateTime createdAt;

  const SavedPlan({
    required this.id,
    required this.name,
    required this.config,
    this.models = const [],
    required this.createdAt,
  });

  SavedPlan copyWith({String? name, List<ModelSpec>? models}) => SavedPlan(
    id: id,
    name: name ?? this.name,
    config: config,
    models: models ?? this.models,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'config': config.toJson(),
    'models': [for (final model in models) model.toJson()],
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedPlan.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'];
    return SavedPlan(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '未命名方案').toString(),
      config: PlannerConfig.fromJson(
        (json['config'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      models: [
        if (rawModels is List)
          for (final item in rawModels)
            if (item is Map) ModelSpec.fromJson(item.cast<String, dynamic>()),
      ],
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
