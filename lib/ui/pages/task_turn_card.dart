import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/calculator.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 按任务模式下的逐轮成本与缓存命中率曲线。
class TaskTurnCard extends StatefulWidget {
  final AppState state;

  const TaskTurnCard({super.key, required this.state});

  @override
  State<TaskTurnCard> createState() => _TaskTurnCardState();
}

class _TaskTurnCardState extends State<TaskTurnCard> {
  static const int _maxRenderedTurns = 60;
  String? _modelId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final config = state.config;
    if (config.calcMode != CalcMode.perTask) {
      return const SizedBox.shrink();
    }
    final models = state.visibleModels;
    if (models.isEmpty) return const SizedBox.shrink();

    final fallbackId = config.mix.isNotEmpty
        ? config.mix.first.modelId
        : kBaseModelId;
    final selected = state.modelById(_modelId ?? '');
    final fallback = state.modelById(fallbackId);
    final model = (selected != null && !selected.hidden)
        ? selected
        : (fallback != null && !fallback.hidden ? fallback : models.first);

    final points = taskTurnBreakdown(model, config);
    if (points.isEmpty) return const SizedBox.shrink();
    final maxCost = points.fold<double>(
      0,
      (max, point) => point.cost > max ? point.cost : max,
    );
    final totalCost = points.fold<double>(0, (sum, point) => sum + point.cost);
    final totalContext = points.fold<double>(
      0,
      (sum, point) => sum + point.contextTokens,
    );
    final averageCache = totalContext <= 0
        ? 0.0
        : points.fold<double>(
                0,
                (sum, point) => sum + point.contextTokens * point.cacheHitRate,
              ) /
              totalContext;
    final scheme = Theme.of(context).colorScheme;

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '逐轮成本',
            hint: '按当前任务设置逐轮展示上下文、缓存命中率与成本；开启逐轮缓存曲线后可看到冷启动和爬升。',
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: '模型',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: model.id,
                isExpanded: true,
                isDense: true,
                items: [
                  for (final item in models)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(item.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _modelId = value);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TurnStat(
                  label: '每任务成本',
                  value: formatMoney(totalCost, config.currency),
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TurnStat(
                  label: '加权缓存率',
                  value: formatPercent(averageCache, decimals: 0),
                  color: AppColors.aqua,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TurnStat(
                  label: '轮次',
                  value: '${points.length}',
                  color: scheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final point in points.take(_maxRenderedTurns))
            _TurnRow(point: point, maxCost: maxCost, currency: config.currency),
          if (points.length > _maxRenderedTurns) ...[
            const SizedBox(height: 6),
            Text(
              '仅展示前 $_maxRenderedTurns 轮，共 ${points.length} 轮。',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.42),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TurnStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _TurnStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: scheme.onSurface.withValues(alpha: 0.48),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TurnRow extends StatelessWidget {
  final TaskTurnPoint point;
  final double maxCost;
  final Currency currency;

  const _TurnRow({
    required this.point,
    required this.maxCost,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = point.longContext ? scheme.tertiary : scheme.secondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#${point.turn}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface.withValues(alpha: 0.5),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '上下文 ${formatTokens(point.contextTokens)}',
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '缓存 ${formatPercent(point.cacheHitRate, decimals: 0)}',
                      style: TextStyle(fontSize: 10.5, color: AppColors.aqua),
                    ),
                    if (point.longContext) ...[
                      const SizedBox(width: 6),
                      const Pill(
                        text: '长上下文',
                        color: AppColors.aqua,
                        outlined: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: maxCost <= 0 ? 0 : point.cost / maxCost,
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.8,
                    ),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 76,
            child: Text(
              formatMoney(point.cost, currency),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
