import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../logic/quota.dart';
import '../../models/model_spec.dart';
import '../../models/plan_config.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/inputs.dart';

/// OpenCode Go / Go Plus 的月度额度与 5 小时 / 每周 / 每月窗口估算。
class QuotaCard extends StatefulWidget {
  final AppState state;

  const QuotaCard({super.key, required this.state});

  @override
  State<QuotaCard> createState() => _QuotaCardState();
}

class _QuotaCardState extends State<QuotaCard> {
  String? _modelId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    final models = state.visibleModels;
    if (models.isEmpty) return const SizedBox.shrink();

    final fallbackId = state.config.mix.isNotEmpty
        ? state.config.mix.first.modelId
        : kBaseModelId;
    final selected = state.modelById(_modelId ?? '');
    final fallback = state.modelById(fallbackId);
    final model = (selected != null && !selected.hidden)
        ? selected
        : (fallback != null && !fallback.hidden ? fallback : models.first);
    final plan = state.planConfig;
    final perTask = state.config.calcMode == CalcMode.perTask;
    final quota = computeQuota(model: model, config: state.config, plan: plan);
    final allowance = quota.allowance;
    final unit = quota.unit;
    final valueMultiplier = quota.valueMultiplier;
    final breakEvenUnits = quota.breakEvenUnits;
    final breakEvenTokens = quota.breakEvenTokens;
    final windows = quota.windows;

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '套餐限额',
            hint: '按当前模型与调用画像，估算 Go / Go Plus 的 5 小时、每周、每月窗口；额度单位为美元。',
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<PlanTier>(
              segments: const [
                ButtonSegment(value: PlanTier.go, label: Text('Go')),
                ButtonSegment(value: PlanTier.goPlus, label: Text('Go Plus')),
                ButtonSegment(value: PlanTier.custom, label: Text('自定义')),
              ],
              selected: {plan.tier},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  state.setPlanTier(selection.first),
            ),
          ),
          const SizedBox(height: 10),
          if (plan.tier == PlanTier.custom) ...[
            Row(
              children: [
                Expanded(
                  child: TokenField(
                    label: '套餐价格',
                    value: plan.price,
                    suffix: 'USD',
                    icon: Icons.payments_outlined,
                    onChanged: state.setPlanPrice,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TokenField(
                    label: '月度额度',
                    value: plan.allowance,
                    suffix: 'USD',
                    icon: Icons.account_balance_wallet_outlined,
                    onChanged: state.setPlanAllowance,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ] else
            Text(
              '${plan.tier.priceLabel} · 默认额度 '
              '${formatMoney(plan.allowance, Currency.usd)} / 月',
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuotaStat(
                  label: '月度额度',
                  value: formatMoney(allowance, Currency.usd),
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuotaStat(
                  label: '额度倍率',
                  value: plan.price <= 0
                      ? '—'
                      : formatMultiplier(valueMultiplier),
                  color: AppColors.aqua,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuotaStat(
                  label: '每${perTask ? '任务' : '请求'}',
                  value: formatMoney(unit.cost, Currency.usd),
                  color: scheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final (index, window) in windows.indexed) ...[
            _QuotaWindowRow(
              label: window.label,
              share: window.share,
              allowance: window.allowance,
              units: window.units,
              requests: window.requests,
              tokens: window.tokens,
              perTask: perTask,
            ),
            if (index != windows.length - 1) const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          Container(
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
                  plan.price <= 0
                      ? '免费套餐：额度全部为节省金额'
                      : '按量付费回本点：约 '
                            '${formatTokens(breakEvenUnits)} '
                            '${perTask ? '个任务' : '次请求'}'
                            '（${formatTokens(breakEvenTokens)} tokens）',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _modelAllowanceLabel(model, plan),
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.45,
                    color: scheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _modelAllowanceLabel(ModelSpec model, PlanConfig plan) {
    final hasSpecific = switch (plan.tier) {
      PlanTier.go => model.goAllowance != null,
      PlanTier.goPlus => model.goPlusAllowance != null,
      PlanTier.custom => false,
    };
    if (hasSpecific) {
      return '${model.name} 使用模型库里的专属额度；可在模型编辑器中修改。';
    }
    return '${model.name} 未设置专属额度，使用套餐默认额度；可在模型编辑器中覆盖。';
  }
}

class _QuotaStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _QuotaStat({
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

class _QuotaWindowRow extends StatelessWidget {
  final String label;
  final double share;
  final double allowance;
  final double units;
  final double requests;
  final double tokens;
  final bool perTask;

  const _QuotaWindowRow({
    required this.label,
    required this.share,
    required this.allowance,
    required this.units,
    required this.requests,
    required this.tokens,
    required this.perTask,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 54,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${formatPercent(share, decimals: 0)} 额度 · '
              '${formatMoney(allowance, Currency.usd)}',
              style: TextStyle(
                fontSize: 10.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
            const Spacer(),
            Text(
              '${formatTokens(tokens)} tokens',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface.withValues(alpha: 0.85),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            perTask
                ? '≈ ${formatTokens(units)} 个任务 · '
                      '${formatTokens(requests)} 轮'
                : '≈ ${formatTokens(units)} 次请求',
            style: TextStyle(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.42),
            ),
          ),
        ),
      ],
    );
  }
}
