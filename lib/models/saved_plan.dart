import 'planner_config.dart';

class SavedPlan {
  final String id;
  final String name;
  final PlannerConfig config;
  final DateTime createdAt;

  const SavedPlan({
    required this.id,
    required this.name,
    required this.config,
    required this.createdAt,
  });

  SavedPlan copyWith({String? name}) => SavedPlan(
        id: id,
        name: name ?? this.name,
        config: config,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'config': config.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedPlan.fromJson(Map<String, dynamic> json) => SavedPlan(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '未命名方案').toString(),
        config: PlannerConfig.fromJson(
          (json['config'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        createdAt:
            DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
                DateTime.now(),
      );
}
