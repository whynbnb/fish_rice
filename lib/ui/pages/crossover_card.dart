import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/calculator.dart';
import '../../logic/crossover.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 两个模型的缓存率与输入长度交叉点。
class CrossoverCard extends StatefulWidget {
  final AppState state;

  const CrossoverCard({super.key, required this.state});

  @override
  State<CrossoverCard> createState() => _CrossoverCardState();
}

class _CrossoverCardState extends State<CrossoverCard> {
  String? _aId;
  String? _bId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final models = state.visibleModels;
    if (models.length < 2) return const SizedBox.shrink();

    final a = _resolve(models, _aId, models.first);
    final b = _resolve(
      models,
      _bId,
      models.firstWhere(
        (model) => model.id != a.id,
        orElse: () => models.first,
      ),
    );
    final scheme = Theme.of(context).colorScheme;
    final config = state.config;

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '模型交叉点',
            hint: '比较两个模型在当前调用画像下的成本；缓存率与输入长度变化时，便宜的一方可能反转。',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ModelDropdown(
                  label: '模型 A',
                  models: models,
                  selected: a,
                  onChanged: (value) {
                    setState(() {
                      _aId = value;
                      if (_bId == value) _bId = null;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ModelDropdown(
                  label: '模型 B',
                  models: models,
                  selected: b,
                  onChanged: (value) => setState(() => _bId = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (a.id == b.id)
            const EmptyHint(
              message: '请选择两个不同的模型。',
              icon: Icons.compare_arrows_rounded,
            )
          else ...[
            _CurrentCostRow(a: a, b: b, config: config),
            const SizedBox(height: 14),
            _CacheCrossoverBlock(a: a, b: b, config: config),
            const SizedBox(height: 14),
            _InputCrossoverBlock(a: a, b: b, config: config),
            const SizedBox(height: 10),
            Text(
              '交叉点基于当前调用画像与模型倍率；长上下文阶梯会让成本在阈值处跳变。',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.45,
                color: scheme.onSurface.withValues(alpha: 0.42),
              ),
            ),
          ],
        ],
      ),
    );
  }

  ModelSpec _resolve(List<ModelSpec> models, String? id, ModelSpec fallback) {
    final selected = widget.state.modelById(id ?? '');
    if (selected != null && !selected.hidden) return selected;
    return fallback;
  }
}

class _ModelDropdown extends StatelessWidget {
  final String label;
  final List<ModelSpec> models;
  final ModelSpec selected;
  final ValueChanged<String> onChanged;

  const _ModelDropdown({
    required this.label,
    required this.models,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected.id,
          isExpanded: true,
          isDense: true,
          items: [
            for (final model in models)
              DropdownMenuItem(
                value: model.id,
                child: Text(model.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _CurrentCostRow extends StatelessWidget {
  final ModelSpec a;
  final ModelSpec b;
  final PlannerConfig config;

  const _CurrentCostRow({
    required this.a,
    required this.b,
    required this.config,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final aCost = effectiveUnitCost(a, config);
    final bCost = effectiveUnitCost(b, config);
    final cheap = aCost < bCost ? a : b;
    final high = aCost > bCost ? aCost : bCost;
    final gap = high <= 0 ? 0.0 : (aCost - bCost).abs() / high;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '当前参数：${a.name} '
            '${formatUnitPrice(aCost, config.currency)}/1M · '
            '${b.name} ${formatUnitPrice(bCost, config.currency)}/1M',
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${cheap.name} 更便宜 ${formatPercent(gap, decimals: 0)}',
            style: TextStyle(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.48),
            ),
          ),
        ],
      ),
    );
  }
}

class _CacheCrossoverBlock extends StatelessWidget {
  final ModelSpec a;
  final ModelSpec b;
  final PlannerConfig config;

  const _CacheCrossoverBlock({
    required this.a,
    required this.b,
    required this.config,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final crossover = cacheCrossover(a, b, config);
    final cheaperAtZero = crossover.aCheaperAtZero ? a : b;
    final cheaperAtOne = crossover.aCheaperAtZero ? b : a;
    final text = crossover.hasCross
        ? '缓存率约 ${formatPercent(crossover.rate!, decimals: 0)} 时两者持平；'
              '低于时 ${cheaperAtZero.name} 更便宜，'
              '高于时 ${cheaperAtOne.name} 更便宜。'
        : '缓存率 0–100% 内没有交叉，${cheaperAtZero.name} 始终更便宜。';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '缓存率交叉',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.5,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

class _InputCrossoverBlock extends StatelessWidget {
  final ModelSpec a;
  final ModelSpec b;
  final PlannerConfig config;

  const _InputCrossoverBlock({
    required this.a,
    required this.b,
    required this.config,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final crossover = inputCrossover(a, b, config);
    final cheaperBelow = crossover.aCheaperBelow ? a : b;
    final cheaperAbove = crossover.aCheaperBelow ? b : a;
    final summary = crossover.hasCross
        ? '输入约 ${formatTokens(crossover.firstCrossover!)} 时交叉；'
              '低于时 ${cheaperBelow.name} 更便宜，'
              '高于时 ${cheaperAbove.name} 更便宜。'
        : '当前输入范围内没有交叉，${cheaperBelow.name} 始终更便宜。';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '输入长度交叉',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          summary,
          style: TextStyle(
            fontSize: 10.5,
            height: 1.5,
            color: scheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(width: 54),
            Expanded(
              child: Text(
                'A ${formatUnitPrice(crossover.points.first.aCost, config.currency)}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 10),
              ),
            ),
            Expanded(
              child: Text(
                'B ${formatUnitPrice(crossover.points.first.bCost, config.currency)}',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 10),
              ),
            ),
            const SizedBox(width: 64),
          ],
        ),
        const SizedBox(height: 4),
        for (final point in crossover.points)
          _InputRow(
            point: point,
            a: a,
            b: b,
            currency: config.currency,
            longContextA: a.usesLongContext(point.inputTokens),
            longContextB: b.usesLongContext(point.inputTokens),
          ),
      ],
    );
  }
}

class _InputRow extends StatelessWidget {
  final InputCrossoverPoint point;
  final ModelSpec a;
  final ModelSpec b;
  final Currency currency;
  final bool longContextA;
  final bool longContextB;

  const _InputRow({
    required this.point,
    required this.a,
    required this.b,
    required this.currency,
    required this.longContextA,
    required this.longContextB,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final winner = point.aCheaper ? a : b;
    final color = AppColors.modelColor(
      winner.colorIndex,
      Theme.of(context).brightness,
    );
    final tone = scheme.onSurface.withValues(alpha: 0.55);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            child: Text(
              formatTokens(point.inputTokens),
              style: TextStyle(
                fontSize: 10,
                color: tone,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${formatUnitPrice(point.aCost, currency)}'
              '${longContextA ? ' · 长' : ''}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10,
                color: point.aCheaper ? color : tone,
                fontWeight: point.aCheaper ? FontWeight.w700 : FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${formatUnitPrice(point.bCost, currency)}'
              '${longContextB ? ' · 长' : ''}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10,
                color: !point.aCheaper ? color : tone,
                fontWeight: !point.aCheaper ? FontWeight.w700 : FontWeight.w400,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 52,
            child: Text(
              winner.name,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
