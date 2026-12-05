import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/call_profiles.dart';
import '../../logic/calculator.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/inputs.dart';
import 'planner_result.dart';
import 'quota_card.dart';
import 'task_turn_card.dart';
import 'build_estimate_card.dart';

class PlannerPage extends StatelessWidget {
  final AppState state;

  const PlannerPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        final plan = state.plan;

        final left = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BudgetCard(state: state),
            const SizedBox(height: 16),
            _MixCard(state: state),
            const SizedBox(height: 16),
            _ParamsCard(state: state),
            const SizedBox(height: 16),
            QuotaCard(state: state),
          ],
        );

        final right = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlanResultCard(state: state, plan: plan),
            const SizedBox(height: 16),
            BuildEstimateCard(state: state),
            const SizedBox(height: 16),
            PlanBreakdownCard(state: state, plan: plan),
            const SizedBox(height: 16),
            TaskTurnCard(state: state),
          ],
        );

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
                  _Header(state: state),
                  const SizedBox(height: 22),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: left),
                        const SizedBox(width: 18),
                        Expanded(flex: 6, child: right),
                      ],
                    )
                  else ...[
                    _BudgetCard(state: state),
                    const SizedBox(height: 16),
                    PlanResultCard(state: state, plan: plan),
                    const SizedBox(height: 16),
                    BuildEstimateCard(state: state),
                    const SizedBox(height: 16),
                    _MixCard(state: state),
                    const SizedBox(height: 16),
                    _ParamsCard(state: state),
                    const SizedBox(height: 16),
                    PlanBreakdownCard(state: state, plan: plan),
                    const SizedBox(height: 16),
                    TaskTurnCard(state: state),
                    const SizedBox(height: 16),
                    QuotaCard(state: state),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final AppState state;

  const _Header({required this.state});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 700;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '用量规划',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: wide ? 32 : 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const InfoHint(message: '设定预算与缓存率，算出这条大肥鱼还能吃掉多少米饭。'),
                  const SizedBox(width: 8),
                  const Pill(
                    text: 'token plan',
                    color: AppColors.aqua,
                    icon: Icons.auto_awesome_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (wide)
          Pill(
            text:
                '${state.config.periodDays > 0 ? '${state.config.periodDays} 天周期' : '一次性'} · ${state.currency.code}',
            icon: Icons.calendar_today_rounded,
            outlined: true,
          ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final AppState state;

  const _BudgetCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final config = state.config;
    const quick = [10.0, 50.0, 100.0, 500.0];

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: const SectionHeader(title: '目标预算')),
              SegmentedButton<Currency>(
                segments: const [
                  ButtonSegment(value: Currency.usd, label: Text('USD')),
                  ButtonSegment(value: Currency.cny, label: Text('CNY')),
                ],
                selected: {config.currency},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    state.setCurrency(selection.first),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MoneyField(
            value: config.budget,
            currency: config.currency,
            onChanged: state.setBudget,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amount in quick)
                QuickAmount(
                  label: '${config.currency.symbol}${amount.round()}',
                  selected: (config.budget - amount).abs() < 0.001,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    state.setBudget(amount);
                  },
                ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '周期',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('单次')),
                  ButtonSegment(value: 7, label: Text('每周')),
                  ButtonSegment(value: 30, label: Text('每月')),
                ],
                selected: {config.periodDays},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    state.setPeriodDays(selection.first),
              ),
            ],
          ),
          if (config.periodDays > 0) ...[
            const SizedBox(height: 10),
            Text(
              '每天预算约 ${formatMoney(config.budget / config.periodDays, config.currency)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ParamsCard extends StatelessWidget {
  final AppState state;

  const _ParamsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final config = state.config;
    final scheme = Theme.of(context).colorScheme;
    final currentProfileId = callProfileById(config.profileId) == null
        ? kCustomProfileId
        : config.profileId;
    final input = config.inputPerRequest;
    final output = config.outputPerRequest;
    final ratio = output <= 0 ? 0.0 : input / output;
    final taskInput = sessionInputTokens(config);
    final taskOutput =
        (config.outputPerRequest + config.reasoningTokensPerTurn) *
        config.turnsPerTask;

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '调用画像',
            hint: '缓存命中率、输入输出比例和峰时占比越接近真实使用，估算越准。',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: '预设',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: currentProfileId,
                      isExpanded: true,
                      isDense: true,
                      items: [
                        for (final profile in kCallProfiles)
                          DropdownMenuItem(
                            value: profile.id,
                            child: Text(
                              profile.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        const DropdownMenuItem(
                          value: kCustomProfileId,
                          child: Text('自定义'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        if (value == kCustomProfileId) {
                          state.markCustomProfile();
                        } else {
                          state.applyCallProfile(value);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const InfoHint(
                message: '预设来自 opencode 的限额假设与 2026 年 10 月 coding agent 统计；选择后仍可手动调整，调整后显示为自定义。',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      '计算口径',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    const InfoHint(
                      message: '按请求：每条请求使用固定输入输出。按任务：模拟一个多轮 agent 任务，上下文随轮次增长，可启用压缩。',
                    ),
                  ],
                ),
              ),
              SegmentedButton<CalcMode>(
                segments: const [
                  ButtonSegment(value: CalcMode.perRequest, label: Text('按请求')),
                  ButtonSegment(value: CalcMode.perTask, label: Text('按任务')),
                ],
                selected: {config.calcMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    state.setCalcMode(selection.first),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (config.calcMode == CalcMode.perTask) ...[
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        '逐轮缓存曲线',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.62),
                        ),
                      ),
                      const InfoHint(
                        message: '首轮通常冷启动，缓存命中率低；后续轮次随着上下文复用逐步升高。开启后按逐轮命中率计算。',
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: config.cacheCurveEnabled,
                  onChanged: state.setCacheCurveEnabled,
                ),
              ],
            ),
            if (config.cacheCurveEnabled) ...[
              LabeledSlider(
                label: '首轮缓存命中率',
                valueText: formatPercent(
                  config.firstTurnCacheHitRate,
                  decimals: 0,
                ),
                value: config.firstTurnCacheHitRate,
                min: 0,
                max: 1,
                divisions: 100,
                onChanged: state.setFirstTurnCacheHitRate,
                info: '第一条请求没有可复用的前缀，命中率通常明显低于稳定值。',
              ),
              LabeledSlider(
                label: '稳定缓存命中率',
                valueText: formatPercent(
                  config.steadyCacheHitRate,
                  decimals: 0,
                ),
                value: config.steadyCacheHitRate,
                min: 0,
                max: 1,
                divisions: 100,
                onChanged: state.setSteadyCacheHitRate,
                info: '上下文稳定后达到的缓存命中率，通常接近历史实测值。',
              ),
              Row(
                children: [
                  Text(
                    '达到稳定命中率需要',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.62),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 120,
                    child: TokenField(
                      label: '爬升轮次',
                      value: config.cacheRampTurns.toDouble(),
                      suffix: '轮',
                      icon: Icons.timeline_rounded,
                      onChanged: state.setCacheRampTurns,
                    ),
                  ),
                ],
              ),
            ] else
              _cacheModeControls(context, config, scheme),
          ] else
            _cacheModeControls(context, config, scheme),
          LabeledSlider(
            label: '缓存写入占比',
            valueText: formatPercent(config.cacheWriteShare, decimals: 0),
            value: config.cacheWriteShare,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: state.setCacheWriteShare,
            info: '未命中的输入里有多大比例写入缓存，按 cache write 价格计费；不确定时保持 0。',
          ),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      '缓存写入 TTL',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: scheme.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                    const InfoHint(
                      message:
                          '短时对应 5 / 30 分钟，长时对应 1 / 12 小时；只有模型库配置了长时写入价时才会生效。',
                    ),
                  ],
                ),
              ),
              SegmentedButton<CacheTtl>(
                segments: const [
                  ButtonSegment(value: CacheTtl.standard, label: Text('短时')),
                  ButtonSegment(value: CacheTtl.extended, label: Text('长时')),
                ],
                selected: {config.cacheTtl},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    state.setCacheTtl(selection.first),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (config.calcMode == CalcMode.perTask) ...[
            Row(
              children: [
                Expanded(
                  child: TokenField(
                    label: '初始上下文',
                    value: input,
                    icon: Icons.download_rounded,
                    onChanged: state.setInputPerRequest,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TokenField(
                    label: '每轮输出',
                    value: output,
                    icon: Icons.upload_rounded,
                    onChanged: state.setOutputPerRequest,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TokenField(
                    label: '每任务轮次',
                    value: config.turnsPerTask.toDouble(),
                    suffix: '轮',
                    icon: Icons.repeat_rounded,
                    onChanged: state.setTurnsPerTask,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TokenField(
                    label: '每轮新增上下文',
                    value: config.contextGrowthPerTurn,
                    icon: Icons.trending_up_rounded,
                    onChanged: state.setContextGrowthPerTurn,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        '启用上下文压缩',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.62),
                        ),
                      ),
                      const InfoHint(
                        message: '压缩会用一次摘要调用替换历史上下文，减少后续重发；压缩本身也计入成本。',
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: config.compactionEnabled,
                  onChanged: state.setCompactionEnabled,
                ),
              ],
            ),
            if (config.compactionEnabled) ...[
              Row(
                children: [
                  Expanded(
                    child: TokenField(
                      label: '压缩轮次',
                      value: config.compactionTurn.toDouble(),
                      suffix: '轮',
                      icon: Icons.compress_rounded,
                      onChanged: state.setCompactionTurn,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TokenField(
                      label: '压缩后上下文',
                      value: config.compactedContextTokens,
                      icon: Icons.data_usage_rounded,
                      onChanged: state.setCompactedContextTokens,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '每任务约 ${formatTokens(taskInput + taskOutput)} tokens'
              '（输入 ${formatTokens(taskInput)} / 输出 ${formatTokens(taskOutput)}）'
              ' · ${config.turnsPerTask} 轮',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: TokenField(
                    label: '典型输入',
                    value: input,
                    icon: Icons.download_rounded,
                    onChanged: state.setInputPerRequest,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TokenField(
                    label: '典型输出',
                    value: output,
                    icon: Icons.upload_rounded,
                    onChanged: state.setOutputPerRequest,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '每条请求约 ${formatTokens(input + output + config.reasoningTokensPerTurn)} tokens，输入:输出 ≈ ${formatRatio(ratio)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TokenField(
            label: config.calcMode == CalcMode.perTask
                ? '每轮推理 token'
                : '每请求推理 token',
            value: config.reasoningTokensPerTurn,
            icon: Icons.psychology_outlined,
            onChanged: state.setReasoningTokensPerTurn,
          ),
          const SizedBox(height: 4),
          Text(
            '推理 / thinking token 按输出价计费，已计入输出与总 token。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
          if (state.plan.usages.any((usage) => usage.longContext)) ...[
            const SizedBox(height: 8),
            Pill(
              text: '当前输入已进入长上下文档位',
              color: scheme.tertiary,
              icon: Icons.stacked_line_chart_rounded,
            ),
          ],
          const SizedBox(height: 14),
          LabeledSlider(
            label: '峰时占比',
            valueText: formatPercent(config.peakShare, decimals: 0),
            value: config.peakShare,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: state.setPeakShare,
            info: '峰时价格 = 平时价格 × 各模型的峰时倍数；峰时 + 谷时不超过 100%，其余为平时。',
          ),
          LabeledSlider(
            label: '谷时占比',
            valueText: formatPercent(config.offPeakShare, decimals: 0),
            value: config.offPeakShare,
            min: 0,
            max: 1,
            divisions: 20,
            onChanged: state.setOffPeakShare,
            info: '谷时价格 = 平时价格 × 各模型的谷时倍数，例如 0.5× 表示半价。',
          ),
        ],
      ),
    );
  }

  Widget _cacheModeControls(
    BuildContext context,
    PlannerConfig config,
    ColorScheme scheme,
  ) {
    final structure = config.inputMode == InputMode.tokenStructure;
    final prefix = config.calcMode == CalcMode.perTask ? '初始' : '';
    final fresh = config.inputPerRequest * (1 - config.cacheHitRate);
    final cacheRead = config.inputPerRequest * config.cacheHitRate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Text(
                    '缓存输入方式',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: scheme.onSurface.withValues(alpha: 0.62),
                    ),
                  ),
                  const InfoHint(
                    message: '缓存率：直接设置命中比例。token 结构：分别填写新鲜输入与缓存读取，自动换算总输入和命中率。',
                  ),
                ],
              ),
            ),
            SegmentedButton<InputMode>(
              segments: const [
                ButtonSegment(value: InputMode.cacheRate, label: Text('缓存率')),
                ButtonSegment(
                  value: InputMode.tokenStructure,
                  label: Text('token 结构'),
                ),
              ],
              selected: {config.inputMode},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  state.setInputMode(selection.first),
            ),
          ],
        ),
        if (structure) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TokenField(
                  label: '$prefix新鲜输入',
                  value: fresh,
                  icon: Icons.input_rounded,
                  onChanged: state.setFreshInputTokens,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TokenField(
                  label: '$prefix缓存读取',
                  value: cacheRead,
                  icon: Icons.cached_rounded,
                  onChanged: state.setCacheReadTokens,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '总输入 ${formatTokens(config.inputPerRequest)} · '
            '缓存率 ${formatPercent(config.cacheHitRate, decimals: 1)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: scheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ] else
          LabeledSlider(
            label: '理论缓存命中率',
            valueText: formatPercent(config.cacheHitRate, decimals: 0),
            value: config.cacheHitRate,
            min: 0,
            max: 1,
            divisions: 100,
            onChanged: state.setCacheHitRate,
            info: '缓存命中的输入按 cache input 计价，通常比普通输入便宜一个数量级。',
          ),
      ],
    );
  }

  String formatRatio(double ratio) {
    if (!ratio.isFinite || ratio <= 0) return '—';
    if (ratio >= 10) return ratio.toStringAsFixed(0);
    if (ratio >= 1) return ratio.toStringAsFixed(1);
    return ratio.toStringAsFixed(2);
  }
}

class _MixCard extends StatelessWidget {
  final AppState state;

  const _MixCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final config = state.config;
    final entries = config.mix;
    final totalWeight = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.weight,
    );
    final available = [
      for (final model in state.visibleModels)
        if (!entries.any((entry) => entry.modelId == model.id)) model,
    ];

    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: SectionHeader(
                  title: '模型混搭',
                  hint: '按预算分：把目标金额按权重切给每个模型；按用量分：按 token 使用比例混搭，自动分摊费用。',
                ),
              ),
              SegmentedButton<MixMode>(
                segments: const [
                  ButtonSegment(value: MixMode.budgetShare, label: Text('预算')),
                  ButtonSegment(value: MixMode.usageShare, label: Text('用量')),
                ],
                selected: {config.mixMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    state.setMixMode(selection.first),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            const EmptyHint(message: '还没有选择模型，先加一个吧')
          else
            for (final entry in entries) ...[
              _MixRow(state: state, entry: entry, totalWeight: totalWeight),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: available.isEmpty
                      ? null
                      : () => _showModelPicker(context, available),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('添加模型'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              if (totalWeight > 0 && (totalWeight - 1).abs() > 0.01) ...[
                const SizedBox(width: 10),
                Pill(
                  text: '权重合计 ${formatPercent(totalWeight, decimals: 0)}',
                  color: scheme.secondary,
                  icon: Icons.info_outline_rounded,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showModelPicker(BuildContext context, List<ModelSpec> available) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('添加到混搭'),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        content: SizedBox(
          width: 380,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: available.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final model = available[index];
              final color = AppColors.modelColor(
                model.colorIndex,
                Theme.of(dialogContext).brightness,
              );
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                title: Text(
                  model.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${model.vendor} · ${state.channelName(model.channelId)}',
                ),
                trailing: const Icon(Icons.add_circle_outline_rounded),
                onTap: () {
                  state.addMixModel(model.id);
                  Navigator.of(dialogContext).pop();
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }
}

class _MixRow extends StatelessWidget {
  final AppState state;
  final MixEntry entry;
  final double totalWeight;

  const _MixRow({
    required this.state,
    required this.entry,
    required this.totalWeight,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final model = state.modelById(entry.modelId);
    if (model == null) return const SizedBox.shrink();
    final color = AppColors.modelColor(
      model.colorIndex,
      Theme.of(context).brightness,
    );
    final normalized = totalWeight > 0 ? entry.weight / totalWeight : 0.0;
    final label = state.config.mixMode == MixMode.budgetShare ? '预算' : '用量';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  model.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Pill(
                text: '$label ${formatPercent(normalized, decimals: 0)}',
                color: color,
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => state.removeMixModel(model.id),
                icon: const Icon(Icons.close_rounded, size: 16),
                visualDensity: VisualDensity.compact,
                tooltip: '移出混搭',
              ),
            ],
          ),
          Slider(
            value: entry.weight.clamp(0.0, 1.0),
            max: 1,
            onChanged: (value) => state.setMixWeight(model.id, value),
          ),
          Row(
            children: [
              Text(
                '权重 ${(entry.weight * 100).round()}%',
                style: TextStyle(
                  fontSize: 10.5,
                  color: scheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
              const Spacer(),
              Text(
                '实际份额 ${formatPercent(normalized, decimals: 0)}',
                style: TextStyle(
                  fontSize: 10.5,
                  color: scheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '价格系数',
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const InfoHint(
                message: '当前模型的价格倍率，支持小数、整数和分数，例如 0.8、2、3/4；会同步到模型库，不影响其他模型。',
              ),
              const Spacer(),
              if (model.priceMultiplier != 1)
                Pill(
                  text: '倍率 ${formatMultiplier(model.priceMultiplier)}',
                  color: scheme.secondary,
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 210,
            child: _MultiplierField(
              label: '倍率',
              value: model.priceMultiplier,
              onChanged: (value) =>
                  state.saveModel(model.copyWith(priceMultiplier: value)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '支持小数、整数和分数，例如 0.8 / 2 / 3/4',
            style: TextStyle(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MultiplierField extends StatefulWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  const _MultiplierField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_MultiplierField> createState() => _MultiplierFieldState();
}

class _MultiplierFieldState extends State<_MultiplierField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _text(widget.value));
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus) _sync();
    });
  }

  @override
  void didUpdateWidget(covariant _MultiplierField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _text(double value) {
    final text = value.toStringAsFixed(4);
    return text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  void _sync() {
    final text = _text(widget.value);
    if (_controller.text != text) {
      _controller.text = text;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      keyboardType: TextInputType.text,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: '×',
        isDense: true,
      ),
      onChanged: (text) {
        final value = parseMultiplier(text);
        if (value != null && value > 0) {
          widget.onChanged(value.clamp(0.01, 100.0));
        }
      },
    );
  }
}
