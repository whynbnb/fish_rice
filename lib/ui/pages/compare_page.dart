import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/calculator.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/inputs.dart';
import 'sensitivity_card.dart';
import 'crossover_card.dart';

class ComparePage extends StatelessWidget {
  final AppState state;

  const ComparePage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final config = state.config;
    final entries = <_CompareEntry>[];

    for (final model in state.visibleModels) {
      final result = computePlan(
        config: config.copyWith(
          mix: [MixEntry(modelId: model.id, weight: 1)],
          mixMode: MixMode.budgetShare,
        ),
        models: state.visibleModels,
        allModels: state.models,
      );
      final isFree = result.usages.isEmpty && result.freeModels.isNotEmpty;
      if (result.usages.isEmpty && !isFree) continue;
      entries.add(_CompareEntry(model: model, result: result, isFree: isFree));
    }
    entries.sort((a, b) {
      if (a.isFree != b.isFree) return a.isFree ? -1 : 1;
      return b.result.totalTokens.compareTo(a.result.totalTokens);
    });
    var maxTokens = 0.0;
    for (final entry in entries) {
      if (!entry.isFree && entry.result.totalTokens > maxTokens) {
        maxTokens = entry.result.totalTokens;
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        MediaQuery.sizeOf(context).width >= 1000 ? 30 : 16,
        MediaQuery.sizeOf(context).width >= 1000 ? 28 : 18,
        MediaQuery.sizeOf(context).width >= 1000 ? 30 : 16,
        48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '模型对比',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontSize: MediaQuery.sizeOf(context).width > 700 ? 32 : 27,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 20),
              _ParamSummary(state: state),
              const SizedBox(height: 16),
              GlassCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: '单模型全预算',
                      trailing: Pill(
                        text: config.periodDays <= 0
                            ? '一次性'
                            : '${config.periodDays} 天',
                        color: scheme.primary,
                        icon: Icons.timer_outlined,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (entries.isEmpty)
                      const EmptyHint(message: '模型库没有可见模型，先到模型库开启或添加')
                    else
                      for (var i = 0; i < entries.length; i++) ...[
                        _CompareRow(
                          entry: entries[i],
                          maxTokens: maxTokens,
                          currency: config.currency,
                        ),
                        if (i != entries.length - 1) const SizedBox(height: 18),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _PriceTable(entries: entries, config: config),
              const SizedBox(height: 16),
              _ReverseCard(state: state),
              const SizedBox(height: 16),
              SensitivityCard(state: state),
              const SizedBox(height: 16),
              CrossoverCard(state: state),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompareEntry {
  final ModelSpec model;
  final PlanResult result;
  final bool isFree;

  const _CompareEntry({
    required this.model,
    required this.result,
    required this.isFree,
  });
}

class _ParamSummary extends StatelessWidget {
  final AppState state;

  const _ParamSummary({required this.state});

  @override
  Widget build(BuildContext context) {
    final config = state.config;
    final scheme = Theme.of(context).colorScheme;
    final items = [
      ('预算', formatMoney(config.budget, config.currency)),
      ('币种', config.currency.code),
      ('口径', config.calcMode.label),
      ('缓存率', formatPercent(config.cacheHitRate, decimals: 0)),
      ('缓存 TTL', config.cacheTtl.label),
      (
        '输入 / 输出',
        '${formatTokens(config.inputPerRequest)} / ${formatTokens(config.outputPerRequest)}',
      ),
      ('峰时', formatPercent(config.peakShare, decimals: 0)),
    ];

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      radius: 18,
      child: Wrap(
        spacing: 22,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune_rounded, size: 15, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                '调用画像',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          for (final item in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${item.$1} ',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurface.withValues(alpha: 0.42),
                  ),
                ),
                Text(
                  item.$2,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  final _CompareEntry entry;
  final double maxTokens;
  final Currency currency;

  const _CompareRow({
    required this.entry,
    required this.maxTokens,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.modelColor(
      entry.model.colorIndex,
      Theme.of(context).brightness,
    );

    if (entry.isFree) {
      return Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.model.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          if (entry.model.vendor.isNotEmpty)
            Text(
              entry.model.vendor,
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          const SizedBox(width: 10),
          const Pill(text: '免费', color: AppColors.aqua),
          const SizedBox(width: 12),
          const Text(
            '∞ tokens',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      );
    }

    final usage = entry.result.usages.first;
    final factor = maxTokens <= 0
        ? 0.0
        : (usage.totalTokens / maxTokens).clamp(0.015, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.model.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (entry.model.vendor.isNotEmpty)
              Text(
                entry.model.vendor,
                style: TextStyle(
                  fontSize: 10.5,
                  color: scheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
            const SizedBox(width: 10),
            if (usage.longContext)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Pill(
                  text: '长上下文',
                  color: scheme.tertiary,
                  outlined: true,
                ),
              ),
            Pill(
              text: '${formatMultiplier(usage.multiplier)} DS',
              color: color,
            ),
            const SizedBox(width: 12),
            Text(
              '${formatTokens(usage.totalTokens)} tokens',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 9,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: factor,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color.withValues(alpha: 0.65), color],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Text(
              entry.result.mode == CalcMode.perTask
                  ? '${formatTokens(usage.tasks)} 个任务 · '
                        '${formatTokens(usage.requests)} 轮'
                  : '${formatTokens(usage.requests)} 次请求',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '实际单价 ${formatUnitPrice(usage.unitCostPerMillion, currency)}/1M',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            Text(
              '每天 ${formatTokens(entry.result.dailyTokens)}',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PriceTable extends StatelessWidget {
  final List<_CompareEntry> entries;
  final PlannerConfig config;

  const _PriceTable({required this.entries, required this.config});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: '有效单价',
            hint: '已代入缓存命中率与峰时占比，单位为 ${config.currency.code} / 百万 token。',
          ),
          const SizedBox(height: 14),
          _PriceHeaderRow(currency: config.currency),
          const SizedBox(height: 6),
          for (var i = 0; i < entries.length; i++) ...[
            _PriceDataRow(entry: entries[i], config: config),
            if (i != entries.length - 1)
              Divider(
                height: 18,
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
          ],
        ],
      ),
    );
  }
}

class _PriceHeaderRow extends StatelessWidget {
  final Currency currency;

  const _PriceHeaderRow({required this.currency});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w600,
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
    );
    return Row(
      children: [
        const Expanded(
          flex: 4,
          child: Text('模型', style: TextStyle(fontSize: 10)),
        ),
        Expanded(
          flex: 2,
          child: Text('缓存输入', style: style, textAlign: TextAlign.right),
        ),
        Expanded(
          flex: 2,
          child: Text('输入', style: style, textAlign: TextAlign.right),
        ),
        Expanded(
          flex: 2,
          child: Text('输出', style: style, textAlign: TextAlign.right),
        ),
        Expanded(
          flex: 2,
          child: Text('混合单价', style: style, textAlign: TextAlign.right),
        ),
      ],
    );
  }
}

class _PriceDataRow extends StatelessWidget {
  final _CompareEntry entry;
  final PlannerConfig config;

  const _PriceDataRow({required this.entry, required this.config});

  @override
  Widget build(BuildContext context) {
    final pricing = resolvedPricing(entry.model, config);
    final usage = entry.result.usages.isEmpty
        ? null
        : entry.result.usages.first;
    final color = AppColors.modelColor(
      entry.model.colorIndex,
      Theme.of(context).brightness,
    );
    final cellStyle = const TextStyle(
      fontSize: 11.5,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  entry.model.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            formatUnitPrice(pricing.cacheInput, config.currency),
            textAlign: TextAlign.right,
            style: cellStyle,
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            formatUnitPrice(pricing.input, config.currency),
            textAlign: TextAlign.right,
            style: cellStyle,
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            formatUnitPrice(pricing.output, config.currency),
            textAlign: TextAlign.right,
            style: cellStyle,
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            usage == null
                ? '免费'
                : formatUnitPrice(usage.unitCostPerMillion, config.currency),
            textAlign: TextAlign.right,
            style: cellStyle.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReverseCard extends StatefulWidget {
  final AppState state;

  const _ReverseCard({required this.state});

  @override
  State<_ReverseCard> createState() => _ReverseCardState();
}

enum _ReverseMode { tokens, units }

class _ReverseCardState extends State<_ReverseCard> {
  final _controller = TextEditingController(text: '1B');
  double _target = 1e9;
  _ReverseMode _mode = _ReverseMode.tokens;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setMode(_ReverseMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      if (mode == _ReverseMode.units) {
        _target = 10000;
        _controller.text = '10K';
      } else {
        _target = 1e9;
        _controller.text = '1B';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final config = widget.state.config;
    final perTask = config.calcMode == CalcMode.perTask;
    final rows = <(ModelSpec, double, double, double, double)>[];
    for (final model in widget.state.visibleModels) {
      final result = estimateUsageCost(
        model: model,
        config: config,
        targetTokens: _mode == _ReverseMode.tokens ? _target : null,
        targetUnits: _mode == _ReverseMode.units ? _target : null,
      );
      if (!result.isValid) continue;
      rows.add((
        model,
        result.cost,
        result.tokens,
        result.units,
        result.requests,
      ));
    }
    rows.sort((a, b) => a.$2.compareTo(b.$2));

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '反算预算',
            hint: '先定目标 token 或目标请求 / 任务，再按当前调用画像算出需要多少预算。',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<_ReverseMode>(
                segments: const [
                  ButtonSegment(
                    value: _ReverseMode.tokens,
                    label: Text('目标 token'),
                  ),
                  ButtonSegment(
                    value: _ReverseMode.units,
                    label: Text('目标请求 / 任务'),
                  ),
                ],
                selected: {_mode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) => _setMode(selection.first),
              ),
              Pill(
                text: '按当前调用画像',
                color: scheme.tertiary,
                icon: Icons.swap_horiz_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 280,
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: _mode == _ReverseMode.tokens
                    ? '目标 token'
                    : (perTask ? '目标任务' : '目标请求'),
                suffixText: _mode == _ReverseMode.tokens
                    ? 'tokens'
                    : (perTask ? '个' : '次'),
                prefixIcon: const Icon(Icons.flag_outlined, size: 18),
              ),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              onChanged: (text) {
                final value = parseCompactNumber(text);
                if (value != null && value > 0) {
                  setState(() => _target = value);
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < rows.length; i++) ...[
            _ReverseRow(
              model: rows[i].$1,
              cost: rows[i].$2,
              tokens: rows[i].$3,
              units: rows[i].$4,
              requests: rows[i].$5,
              mode: _mode,
              perTask: perTask,
              currency: config.currency,
            ),
            if (i != rows.length - 1) const SizedBox(height: 10),
          ],
          if (rows.isEmpty) const EmptyHint(message: '没有可计算的模型'),
        ],
      ),
    );
  }
}

class _ReverseRow extends StatelessWidget {
  final ModelSpec model;
  final double cost;
  final double tokens;
  final double units;
  final double requests;
  final _ReverseMode mode;
  final bool perTask;
  final Currency currency;

  const _ReverseRow({
    required this.model,
    required this.cost,
    required this.tokens,
    required this.units,
    required this.requests,
    required this.mode,
    required this.perTask,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = mode == _ReverseMode.tokens
        ? perTask
              ? '≈ ${formatTokens(units)} 个任务 · '
                    '${formatTokens(requests)} 轮'
              : '≈ ${formatTokens(units)} 次请求'
        : perTask
        ? '${formatTokens(tokens)} tokens · ${formatTokens(requests)} 轮'
        : '${formatTokens(tokens)} tokens';
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.modelColor(
              model.colorIndex,
              Theme.of(context).brightness,
            ),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                model.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10,
                  color: scheme.onSurface.withValues(alpha: 0.42),
                ),
              ),
            ],
          ),
        ),
        Text(
          formatMoney(cost, currency),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
