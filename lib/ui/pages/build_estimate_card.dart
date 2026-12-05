import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/build_estimates.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 按当前预算与任务数粗略换算能完成多少任务。
class BuildEstimateCard extends StatelessWidget {
  final AppState state;

  const BuildEstimateCard({super.key, required this.state});

  static const _icons = [
    Icons.edit_note_rounded,
    Icons.bug_report_outlined,
    Icons.terminal_rounded,
    Icons.merge_type_rounded,
    Icons.weekend_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final plan = state.plan;
    if (plan.isEmpty) {
      return const GlassCard(
        padding: EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: '能做什么'),
            EmptyHint(
              message: '填写预算与混搭后，显示粗略的任务换算。',
              icon: Icons.handyman_outlined,
            ),
          ],
        ),
      );
    }

    if (plan.usages.isEmpty && plan.freeModels.isNotEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: '能做什么'),
            const SizedBox(height: 10),
            Text(
              '免费模型不消耗预算，任务量不受预算限制。',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      );
    }

    final estimates = buildEstimates(plan.totalTasks);
    final unitLabel = plan.mode == CalcMode.perTask ? '个任务' : '次请求';
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: '能做什么',
            hint: '按当前预算与调用画像粗略估算；不同项目差异很大，仅作量级参考。',
            trailing: Pill(
              text: '≈ ${formatTokens(plan.totalTasks)} $unitLabel',
              color: scheme.primary,
              icon: Icons.task_alt_rounded,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < estimates.length; i++)
                _BuildTile(
                  estimate: estimates[i],
                  icon: _icons[i % _icons.length],
                  color: AppColors.modelColor(i, Theme.of(context).brightness),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '按请求模式下任务数等于请求数；按任务模式下每个多轮任务计为 1 个任务。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.45,
              color: scheme.onSurface.withValues(alpha: 0.42),
            ),
          ),
        ],
      ),
    );
  }
}

class _BuildTile extends StatelessWidget {
  final BuildEstimate estimate;
  final IconData icon;
  final Color color;

  const _BuildTile({
    required this.estimate,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  estimate.type.label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            formatTokens(estimate.count),
            style: TextStyle(
              fontSize: 20,
              height: 1.05,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${estimate.type.note} · ${estimate.type.requests} 次/个',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              height: 1.35,
              color: scheme.onSurface.withValues(alpha: 0.42),
            ),
          ),
        ],
      ),
    );
  }
}
