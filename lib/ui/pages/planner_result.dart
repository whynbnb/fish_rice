import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/calculator.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PlanResultCard extends StatelessWidget {
  final AppState state;
  final PlanResult plan;

  const PlanResultCard({super.key, required this.state, required this.plan});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = state.config;

    if (plan.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: '可用 token'),
            const EmptyHint(
              message: '填写预算与调用画像，并在混搭中添加模型后显示结果。',
              icon: Icons.water_drop_outlined,
            ),
          ],
        ),
      );
    }

    if (plan.usages.isEmpty && plan.freeModels.isNotEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: '可用 token'),
            const SizedBox(height: 10),
            Text(
              '∞ tokens',
              style: TextStyle(
                fontSize: 42,
                height: 1.05,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.6,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '本次混搭只包含免费模型：'
              '${plan.freeModels.map((model) => model.name).join('、')}。'
              '不消耗预算，token 不限。',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      );
    }

    final cacheCost = plan.usages.fold<double>(0, (s, u) => s + u.cacheCost);
    final range = state.planTokenRange;
    final writeCost = plan.usages.fold<double>(
      0,
      (s, u) => s + u.cacheWriteCost,
    );
    final missCost = plan.usages.fold<double>(0, (s, u) => s + u.missCost);
    final outputCost = plan.usages.fold<double>(0, (s, u) => s + u.outputCost);
    final compactionCost = plan.compactionCost;
    final totalCost =
        cacheCost + writeCost + missCost + outputCost + compactionCost;
    final costParts = [
      _CostPart('缓存输入', cacheCost, const Color(0xFF4FD1C5)),
      if (writeCost > 0) _CostPart('缓存写入', writeCost, const Color(0xFFB08CFF)),
      _CostPart('未命中输入', missCost, const Color(0xFF8AA4FF)),
      _CostPart('输出', outputCost, AppColors.orange),
      if (compactionCost > 0)
        _CostPart('压缩', compactionCost, const Color(0xFFFF8A9B)),
    ];
    final periodLabel = config.periodDays <= 0
        ? '一次性'
        : config.periodDays == 7
        ? '每周额度'
        : '每月额度';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF173F5F), Color(0xFF0D2637)]
              : const [Color(0xFF1D4E76), Color(0xFF123A59)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A2940).withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '可用 token',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              const Spacer(),
              Tooltip(
                message: '保存为方案',
                child: IconButton(
                  onPressed: () {
                    final name = state.saveCurrentScenario();
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('已保存方案：$name')));
                  },
                  icon: Icon(
                    Icons.bookmark_add_outlined,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      periodLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedValue(
                value: plan.totalTokens,
                formatter: formatTokens,
                style: TextStyle(
                  fontSize: MediaQuery.sizeOf(context).width < 480 ? 42 : 52,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2.2,
                  color: Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 10),
                child: Text(
                  'tokens',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            plan.mode == CalcMode.perTask
                ? '≈ ${formatTokens(plan.totalTasks)} 个任务 · '
                      '${formatTokens(plan.totalRequests)} 轮 · '
                      '${config.periodDays <= 0 ? '共' : '每天'} '
                      '${formatTokens(plan.dailyTokens)} tokens'
                : '≈ ${formatTokens(plan.totalRequests)} 次请求 · '
                      '${config.periodDays <= 0 ? '共' : '每天'} '
                      '${formatTokens(plan.dailyTokens)} tokens',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '缓存率 ±${formatPercent(range.delta, decimals: 0)}：'
            '${formatTokens(range.low)} – ${formatTokens(range.high)} tokens',
            style: TextStyle(
              fontSize: 10.5,
              color: Colors.white.withValues(alpha: 0.42),
            ),
          ),
          const SizedBox(height: 20),
          _SplitBar(
            left: plan.totalInput,
            right: plan.totalOutput,
            leftColor: const Color(0xFF8AA4FF),
            rightColor: AppColors.orange,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DarkStat(
                  label: '输入',
                  value: formatTokens(plan.totalInput),
                  color: const Color(0xFFB7C6FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DarkStat(
                  label: '输出',
                  value: formatTokens(plan.totalOutput),
                  color: const Color(0xFFFFC08A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DarkStat(
                  label: '缓存命中',
                  value: formatTokens(plan.totalCached),
                  color: const Color(0xFF8FEBDC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.10)),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '成本构成',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.62),
                ),
              ),
              const Spacer(),
              Text(
                formatMoney(totalCost, config.currency),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.9),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _CostBar(parts: costParts, total: totalCost),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final part in costParts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: part.color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      part.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white.withValues(alpha: 0.52),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      totalCost <= 0
                          ? '—'
                          : formatPercent(part.cost / totalCost, decimals: 0),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.78),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _FooterStat(
                  label: '平均倍率',
                  value: formatMultiplier(plan.blendedMultiplier),
                ),
                _VerticalRule(color: Colors.white.withValues(alpha: 0.12)),
                _FooterStat(
                  label: '混合单价 / 1M',
                  value: formatUnitPrice(plan.blendedUnitCost, config.currency),
                ),
                _VerticalRule(color: Colors.white.withValues(alpha: 0.12)),
                _FooterStat(
                  label: '缓存净省',
                  value: formatMoney(plan.cacheSavings, config.currency),
                  highlight: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CostPart {
  final String label;
  final double cost;
  final Color color;

  const _CostPart(this.label, this.cost, this.color);
}

class _CostBar extends StatelessWidget {
  final List<_CostPart> parts;
  final double total;

  const _CostBar({required this.parts, required this.total});

  @override
  Widget build(BuildContext context) {
    if (total <= 0) {
      return Container(
        height: 9,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 9,
        child: Row(
          children: [
            for (final part in parts)
              if (part.cost > 0)
                Expanded(
                  flex: (part.cost / total * 1000).round().clamp(1, 1000),
                  child: Container(color: part.color),
                ),
          ],
        ),
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  final double left;
  final double right;
  final Color leftColor;
  final Color rightColor;

  const _SplitBar({
    required this.left,
    required this.right,
    required this.leftColor,
    required this.rightColor,
  });

  @override
  Widget build(BuildContext context) {
    final total = left + right;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 7,
        child: Row(
          children: [
            Expanded(
              flex: total <= 0
                  ? 1
                  : (left / total * 1000).round().clamp(1, 999),
              child: Container(color: leftColor),
            ),
            const SizedBox(width: 2),
            Expanded(
              flex: total <= 0
                  ? 1
                  : (right / total * 1000).round().clamp(1, 999),
              child: Container(color: rightColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DarkStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.48),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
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

class _FooterStat extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _FooterStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              color: Colors.white.withValues(alpha: 0.45),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: highlight
                  ? const Color(0xFF8FEBDC)
                  : Colors.white.withValues(alpha: 0.92),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalRule extends StatelessWidget {
  final Color color;

  const _VerticalRule({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: color,
    );
  }
}

class PlanBreakdownCard extends StatelessWidget {
  final AppState state;
  final PlanResult plan;

  const PlanBreakdownCard({super.key, required this.state, required this.plan});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (plan.usages.isEmpty && plan.freeModels.isEmpty) {
      return const SizedBox.shrink();
    }

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: '模型明细',
            trailing: Pill(
              text: state.config.mixMode.label,
              color: scheme.primary,
              icon: Icons.call_split_rounded,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < plan.usages.length; i++) ...[
            _UsageRow(
              usage: plan.usages[i],
              currency: state.config.currency,
              totalTokens: plan.totalTokens,
              mode: plan.mode,
            ),
            if (i != plan.usages.length - 1) const SizedBox(height: 14),
          ],
          if (plan.freeModels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '免费模型：'
              '${plan.freeModels.map((model) => model.name).join('、')}'
              '（不消耗预算，token 不限）',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.45,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '合计',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurface.withValues(alpha: 0.5)),
              ),
              const Spacer(),
              Text(
                '${formatTokens(plan.totalTokens)} tokens · ${formatMoney(plan.totalSpend, state.config.currency)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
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

class _UsageRow extends StatelessWidget {
  final ModelUsage usage;
  final Currency currency;
  final double totalTokens;
  final CalcMode mode;

  const _UsageRow({
    required this.usage,
    required this.currency,
    required this.totalTokens,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppColors.modelColor(
      usage.model.colorIndex,
      Theme.of(context).brightness,
    );
    final tokenShare = totalTokens <= 0 ? 0.0 : usage.totalTokens / totalTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                usage.model.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Pill(text: formatMultiplier(usage.multiplier), color: color),
            if (usage.longContext) ...[
              const SizedBox(width: 6),
              Pill(text: '长上下文', color: scheme.tertiary, outlined: true),
            ],
            const SizedBox(width: 8),
            Text(
              formatTokens(usage.totalTokens),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: tokenShare.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHighest.withValues(
              alpha: 0.8,
            ),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Text(
              mode == CalcMode.perTask
                  ? '${formatTokens(usage.tasks)} 个任务 · '
                        '${formatTokens(usage.requests)} 轮'
                  : '${formatTokens(usage.requests)} 次请求',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.48),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${formatMoney(usage.spend, currency)} · ${formatPercent(usage.share, decimals: 0)} 份额',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.48),
              ),
            ),
            const Spacer(),
            Text(
              '${formatUnitPrice(usage.unitCostPerMillion, currency)}/1M',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.48),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
