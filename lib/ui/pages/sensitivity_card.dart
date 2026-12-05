import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/sensitivity.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 缓存率与输入长度的敏感性分析。
class SensitivityCard extends StatefulWidget {
  final AppState state;

  const SensitivityCard({super.key, required this.state});

  @override
  State<SensitivityCard> createState() => _SensitivityCardState();
}

class _SensitivityCardState extends State<SensitivityCard> {
  String? _modelId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    final models = state.visibleModels;
    if (models.isEmpty) return const SizedBox.shrink();

    final selected = state.modelById(_modelId ?? '');
    final fallback = state.modelById(kBaseModelId);
    final model = (selected != null && !selected.hidden)
        ? selected
        : (fallback != null && !fallback.hidden ? fallback : models.first);
    final config = state.config;
    final budget = config.budget > 0 ? config.budget : 10.0;
    final cachePoints = cacheSensitivity(
      model: model,
      config: config,
      budget: budget,
    );
    final contextPoints = contextSensitivity(model: model, config: config);
    final cacheMax = cachePoints.fold<double>(
      0,
      (max, point) => point.tokens > max ? point.tokens : max,
    );
    final contextMax = contextPoints.fold<double>(
      0,
      (max, point) => point.unitCost > max ? point.unitCost : max,
    );
    final breakEven = cacheWriteBreakEvenReuses(model, config);

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '敏感性',
            hint: '固定预算看缓存率如何改变可用 token；固定调用画像看输入长度如何跨过长上下文阶梯。',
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
          const SizedBox(height: 16),
          Text(
            '缓存率 → 可用 token',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '预算 ${formatMoney(budget, config.currency)}',
            style: TextStyle(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
          const SizedBox(height: 8),
          for (final point in cachePoints)
            _SensitivityRow(
              label: formatPercent(point.rate, decimals: 0),
              fraction: cacheMax <= 0 ? 0.0 : point.tokens / cacheMax,
              value: '${formatTokens(point.tokens)} tokens',
              detail: '${formatUnitPrice(point.unitCost, config.currency)}/1M',
              highlight: (point.rate - config.cacheHitRate).abs() < 0.0005,
              color: AppColors.aqua,
            ),
          const SizedBox(height: 16),
          Text(
            '输入长度 → 混合单价',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          for (final point in contextPoints)
            _SensitivityRow(
              label: formatTokens(point.inputTokens),
              fraction: contextMax <= 0 ? 0.0 : point.unitCost / contextMax,
              value: '${formatUnitPrice(point.unitCost, config.currency)}/1M',
              detail: point.longContext ? '长上下文' : '普通档',
              highlight: point.longContext,
              color: point.longContext ? scheme.tertiary : scheme.secondary,
            ),
          const SizedBox(height: 12),
          Text(
            breakEven == null
                ? '当前模型没有缓存写入溢价，或写入价不高于普通输入。'
                : '缓存写入回本：约 ${formatMultiplier(breakEven)} 次复用'
                      '（写入溢价 ÷ 每次复用的缓存折扣）。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: scheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _SensitivityRow extends StatelessWidget {
  final String label;
  final double fraction;
  final String value;
  final String detail;
  final bool highlight;
  final Color color;

  const _SensitivityRow({
    required this.label,
    required this.fraction,
    required this.value,
    required this.detail,
    required this.highlight,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                color: highlight
                    ? scheme.onSurface
                    : scheme.onSurface.withValues(alpha: 0.6),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: scheme.surfaceContainerHighest.withValues(
                  alpha: 0.8,
                ),
                valueColor: AlwaysStoppedAnimation(
                  highlight ? color : color.withValues(alpha: 0.6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 88,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: highlight
                    ? scheme.onSurface
                    : scheme.onSurface.withValues(alpha: 0.8),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 54,
            child: Text(
              detail,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                color: highlight
                    ? color
                    : scheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
