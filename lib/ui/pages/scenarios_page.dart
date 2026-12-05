import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/calculator.dart';
import '../../models/exchange_rule.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../models/saved_plan.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ScenariosPage extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenPlanner;

  const ScenariosPage({
    super.key,
    required this.state,
    required this.onOpenPlanner,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final plans = state.scenarios;
    final results = {
      for (final plan in plans) plan.id: state.scenarioPlan(plan),
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        wide ? 30 : 16,
        wide ? 28 : 18,
        wide ? 30 : 16,
        48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          '方案',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                fontSize: wide ? 32 : 27,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.8,
                              ),
                        ),
                        const InfoHint(
                          message: '把当前规划器的预算、缓存率、写入占比和混搭保存为方案，多个方案可以并排对比。',
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final name = state.saveCurrentScenario();
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('已保存方案：$name')));
                    },
                    icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                    label: Text(wide ? '保存当前方案' : '保存当前'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (plans.isEmpty)
                const _EmptyScenarios()
              else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    final two = constraints.maxWidth >= 900;
                    final width = two
                        ? (constraints.maxWidth - 16) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (final plan in plans)
                          SizedBox(
                            width: width,
                            child: _ScenarioCard(
                              scenario: plan,
                              plan: results[plan.id]!,
                              onLoad: () => _load(context, plan),
                              onRename: () => _rename(context, plan),
                              onDelete: () => _delete(context, plan),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (plans.length >= 2) ...[
                  const SizedBox(height: 16),
                  _ComparisonTable(
                    plans: plans,
                    results: results,
                    exchange: state.exchange,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _load(BuildContext context, SavedPlan plan) {
    state.applyScenario(plan.id);
    onOpenPlanner();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('已载入「${plan.name}」')));
  }

  Future<void> _rename(BuildContext context, SavedPlan plan) async {
    final controller = TextEditingController(text: plan.name);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重命名方案'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: '名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null) state.renameScenario(plan.id, result);
  }

  Future<void> _delete(BuildContext context, SavedPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('删除「${plan.name}」？'),
        content: const Text('只删除这个方案，规划器和模型价格不受影响。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true) state.removeScenario(plan.id);
  }
}

class _EmptyScenarios extends StatelessWidget {
  const _EmptyScenarios();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bookmarks_outlined,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text('还没有保存的方案', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '在规划器里调整预算、缓存率和混搭后，点右上角「保存当前方案」。'
            '保存多个 95% / 98% 缓存、1:3 / 1:1 混搭的方案，就能在这里并排对比。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              height: 1.6,
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  final SavedPlan scenario;
  final PlanResult plan;
  final VoidCallback onLoad;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _ScenarioCard({
    required this.scenario,
    required this.plan,
    required this.onLoad,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final config = scenario.config;
    final currency = config.currency;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scenario.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _dateLabel(scenario.createdAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurface.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: '方案操作',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
                onSelected: (value) {
                  if (value == 'rename') onRename();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'rename', child: Text('重命名')),
                  PopupMenuItem(value: 'delete', child: Text('删除方案')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(
                text: '缓存 ${formatPercent(config.cacheHitRate, decimals: 0)}',
                color: AppColors.aqua,
              ),
              if (config.cacheWriteShare > 0)
                Pill(
                  text:
                      '写入 ${formatPercent(config.cacheWriteShare, decimals: 0)}',
                  color: const Color(0xFFB08CFF),
                ),
              Pill(
                text: config.mixMode.label,
                color: scheme.primary,
                outlined: true,
              ),
              Pill(text: formatMoney(config.budget, currency), outlined: true),
            ],
          ),
          const SizedBox(height: 14),
          if (plan.isEmpty)
            const EmptyHint(message: '当前模型库没有可用模型', icon: Icons.waves_rounded)
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AnimatedValue(
                  value: plan.totalTokens,
                  formatter: formatTokens,
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.2,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 5, bottom: 4),
                  child: Text('tokens', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              plan.mode == CalcMode.perTask
                  ? '≈ ${formatTokens(plan.totalTasks)} 个任务 · '
                        '${formatTokens(plan.totalRequests)} 轮 · '
                        '${formatMoney(plan.totalSpend, currency)}'
                  : '≈ ${formatTokens(plan.totalRequests)} 次请求 · '
                        '${formatMoney(plan.totalSpend, currency)}',
              style: TextStyle(
                fontSize: 11,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: '平均倍率',
                    value: formatMultiplier(plan.blendedMultiplier),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniMetric(
                    label: '混合单价 / 1M',
                    value: formatUnitPrice(plan.blendedUnitCost, currency),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniMetric(
                    label: '缓存净省',
                    value: formatMoney(plan.cacheSavings, currency),
                    highlight: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _AllocationBar(plan: plan, currency: currency),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onLoad,
                  icon: const Icon(Icons.arrow_outward_rounded, size: 15),
                  label: const Text('载入规划器'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _dateLabel(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute';
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9.5,
            color: scheme.onSurface.withValues(alpha: 0.42),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: highlight
                ? AppColors.aqua
                : scheme.onSurface.withValues(alpha: 0.9),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _AllocationBar extends StatelessWidget {
  final PlanResult plan;
  final Currency currency;

  const _AllocationBar({required this.plan, required this.currency});

  @override
  Widget build(BuildContext context) {
    if (plan.usages.isEmpty) return const SizedBox.shrink();
    final total = plan.totalTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Row(
              children: [
                for (final usage in plan.usages)
                  Expanded(
                    flex: total <= 0
                        ? 1
                        : (usage.totalTokens / total * 1000).round().clamp(
                            1,
                            1000,
                          ),
                    child: Container(
                      color: AppColors.modelColor(
                        usage.model.colorIndex,
                        Theme.of(context).brightness,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 5,
          children: [
            for (final usage in plan.usages)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.modelColor(
                        usage.model.colorIndex,
                        Theme.of(context).brightness,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(usage.model.name, style: const TextStyle(fontSize: 10)),
                  const SizedBox(width: 4),
                  Text(
                    formatTokens(usage.totalTokens),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.55),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  final List<SavedPlan> plans;
  final Map<String, PlanResult> results;
  final ExchangeRule exchange;

  const _ComparisonTable({
    required this.plans,
    required this.results,
    required this.exchange,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = <_Metric>[
      _Metric(
        label: '总 token',
        value: (plan, currency) => formatTokens(plan.totalTokens),
        score: (plan) => plan.totalTokens,
      ),
      _Metric(
        label: '请求数',
        value: (plan, currency) => formatTokens(plan.totalRequests),
        score: (plan) => plan.totalRequests,
      ),
      _Metric(
        label: '平均倍率',
        value: (plan, currency) => formatMultiplier(plan.blendedMultiplier),
        score: (plan) => plan.blendedMultiplier,
        lowerIsBetter: true,
      ),
      _Metric(
        label: '混合单价 / 1M',
        value: (plan, currency) =>
            formatUnitPrice(plan.blendedUnitCost, currency),
        score: (plan) => plan.blendedUnitCost,
        lowerIsBetter: true,
        monetary: true,
      ),
      _Metric(
        label: '缓存净省',
        value: (plan, currency) => formatMoney(plan.cacheSavings, currency),
        score: (plan) => plan.cacheSavings,
        monetary: true,
      ),
    ];

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '并排对比',
            hint: '每行按数值判断最优并高亮；金额按各方案自己的币种显示。',
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final columnWidth = math.max(
                158.0,
                (constraints.maxWidth - 110) / plans.length,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 110,
                          child: Text(
                            '指标',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (final plan in plans)
                          SizedBox(
                            width: columnWidth,
                            child: Text(
                              plan.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                    for (final metric in metrics) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: _MetricRow(
                          metric: metric,
                          plans: plans,
                          results: results,
                          columnWidth: columnWidth,
                          exchange: exchange,
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: scheme.outlineVariant.withValues(alpha: 0.25),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Metric {
  final String label;
  final String Function(PlanResult plan, Currency currency) value;
  final double Function(PlanResult plan) score;
  final bool lowerIsBetter;

  /// 金额类指标在比较最优项时需要先换算到同一币种。
  final bool monetary;

  const _Metric({
    required this.label,
    required this.value,
    required this.score,
    this.lowerIsBetter = false,
    this.monetary = false,
  });
}

class _MetricRow extends StatelessWidget {
  final _Metric metric;
  final List<SavedPlan> plans;
  final Map<String, PlanResult> results;
  final double columnWidth;
  final ExchangeRule exchange;

  const _MetricRow({
    required this.metric,
    required this.plans,
    required this.results,
    required this.columnWidth,
    required this.exchange,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    double scoreOf(int index) {
      final plan = results[plans[index].id]!;
      final raw = metric.score(plan);
      return metric.monetary
          ? exchange.toUsd(raw, plans[index].config.currency)
          : raw;
    }

    final scores = [
      for (var i = 0; i < plans.length; i++)
        results[plans[i].id]!.isEmpty ? null : scoreOf(i),
    ];
    final valid = scores.whereType<double>();
    double? best;
    if (valid.isNotEmpty) {
      best = metric.lowerIsBetter
          ? valid.reduce(math.min)
          : valid.reduce(math.max);
    }

    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            metric.label,
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
        for (var i = 0; i < plans.length; i++)
          SizedBox(
            width: columnWidth,
            child: Builder(
              builder: (context) {
                final plan = results[plans[i].id]!;
                final isBest =
                    best != null &&
                    scores[i] != null &&
                    (scores[i]! - best).abs() < 1e-9;
                final text = plan.isEmpty
                    ? '—'
                    : metric.value(plan, plans[i].config.currency);
                return Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isBest ? FontWeight.w700 : FontWeight.w500,
                    color: isBest
                        ? AppColors.aqua
                        : scheme.onSurface.withValues(alpha: 0.82),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
