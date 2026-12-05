import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/default_models.dart';
import '../../logic/calculator.dart';
import '../../models/channel.dart';
import '../../models/model_spec.dart';
import '../../models/planner_config.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/inputs.dart';

class ModelsPage extends StatefulWidget {
  final AppState state;

  const ModelsPage({super.key, required this.state});

  @override
  State<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends State<ModelsPage> {
  String _query = '';
  String? _channelFilter;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base =
        state.modelById(kBaseModelId) ??
        (state.models.isNotEmpty ? state.models.first : null);
    final baseUnit = base == null ? 0.0 : effectiveUnitCost(base, state.config);
    final channelFilter = state.channelById(_channelFilter ?? '') == null
        ? null
        : _channelFilter;
    final models = [
      for (final model in state.models)
        if ((channelFilter == null || model.channelId == channelFilter) &&
            (_query.isEmpty ||
                model.name.toLowerCase().contains(_query) ||
                model.vendor.toLowerCase().contains(_query) ||
                model.id.toLowerCase().contains(_query)))
          model,
    ];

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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '模型库',
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(
                                    fontSize:
                                        MediaQuery.sizeOf(context).width > 700
                                        ? 32
                                        : 27,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.8,
                                  ),
                            ),
                            const InfoHint(
                              message:
                                  '数据同步自 opencode.ai/console/go（$kCatalogSnapshot）；人民币价按设置中的汇率规则换算。',
                            ),
                            const SizedBox(width: 6),
                            Pill(
                              text:
                                  '可见 ${state.visibleModels.length} / ${state.models.length}',
                              color: AppColors.aqua,
                              outlined: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SegmentedButton<Currency>(
                        segments: const [
                          ButtonSegment(
                            value: Currency.usd,
                            label: Text('USD'),
                          ),
                          ButtonSegment(
                            value: Currency.cny,
                            label: Text('CNY'),
                          ),
                        ],
                        selected: {state.currency},
                        showSelectedIcon: false,
                        onSelectionChanged: (selection) =>
                            state.setCurrency(selection.first),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => _openEditor(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('添加模型'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: '搜索模型',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('全部'),
                    selected: channelFilter == null,
                    selectedColor: scheme.primary.withValues(alpha: 0.16),
                    checkmarkColor: scheme.primary,
                    onSelected: (_) => setState(() => _channelFilter = null),
                  ),
                  for (final channel in state.channels)
                    ChoiceChip(
                      label: Text(
                        '${channel.name} · ${state.models.where((m) => m.channelId == channel.id).length}',
                      ),
                      selected: channelFilter == channel.id,
                      selectedColor: scheme.primary.withValues(alpha: 0.16),
                      checkmarkColor: scheme.primary,
                      onSelected: (_) =>
                          setState(() => _channelFilter = channel.id),
                    ),
                  ActionChip(
                    avatar: Icon(
                      Icons.tune_rounded,
                      size: 14,
                      color: scheme.primary,
                    ),
                    label: const Text('管理渠道'),
                    onPressed: () => _showChannelsDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (state.models.isEmpty)
                const EmptyHint(
                  message: '模型库是空的。添加一个模型，或者到设置里恢复默认。',
                  icon: Icons.dns_outlined,
                )
              else if (models.isEmpty)
                const EmptyHint(
                  message: '没有匹配的模型。',
                  icon: Icons.search_off_rounded,
                )
              else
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
                        for (final model in models)
                          SizedBox(
                            width: width,
                            child: _ModelCard(
                              state: state,
                              model: model,
                              baseUnit: baseUnit,
                              onEdit: () => _openEditor(context, model),
                            ),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChannelsDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('渠道'),
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (state.channels.length > 8)
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(children: _channelTiles(setDialogState)),
                      ),
                    )
                  else
                    ..._channelTiles(setDialogState),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(
                            hintText: '新渠道名称',
                            isDense: true,
                          ),
                          onSubmitted: (_) {
                            state.addChannel(controller.text);
                            controller.clear();
                            setDialogState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          state.addChannel(controller.text);
                          controller.clear();
                          setDialogState(() {});
                        },
                        child: const Text('添加'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('完成'),
              ),
            ],
          );
        },
      ),
    ).then((_) => controller.dispose());
  }

  List<Widget> _channelTiles(StateSetter setDialogState) {
    return [
      for (final channel in state.channels)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.hub_outlined,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(channel.name),
          subtitle: Text(
            '${state.models.where((model) => model.channelId == channel.id).length} 个模型'
            '${channel.builtIn ? ' · 内置' : ''}',
            style: const TextStyle(fontSize: 10.5),
          ),
          trailing: channel.builtIn
              ? null
              : IconButton(
                  tooltip: '删除渠道',
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  onPressed: () {
                    state.removeChannel(channel.id);
                    setDialogState(() {});
                  },
                ),
        ),
    ];
  }

  void _openEditor(BuildContext context, [ModelSpec? model]) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => ModelEditorDialog(state: state, model: model),
    );
  }
}

class _ModelCard extends StatelessWidget {
  final AppState state;
  final ModelSpec model;
  final double baseUnit;
  final VoidCallback onEdit;

  const _ModelCard({
    required this.state,
    required this.model,
    required this.baseUnit,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currency = state.currency;
    final pricing = model.pricingFor(currency);
    final unit = effectiveUnitCost(model, state.config);
    final multiplier = baseUnit > 0 ? unit / baseUnit : 1.0;
    final color = AppColors.modelColor(
      model.colorIndex,
      Theme.of(context).brightness,
    );

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      [
                        if (model.vendor.isNotEmpty) model.vendor,
                        state.channelName(model.channelId),
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
              if (model.id == kBaseModelId)
                const Pill(
                  text: '基准',
                  color: AppColors.whale,
                  icon: Icons.anchor_rounded,
                ),
              if (model.hidden) const Pill(text: '已隐藏', outlined: true),
              IconButton(
                onPressed: () => state.toggleModelVisibility(model.id),
                icon: Icon(
                  model.hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 17,
                ),
                tooltip: model.hidden ? '显示模型' : '隐藏模型',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              ),
              PopupMenuButton<String>(
                tooltip: '操作',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    _confirmDelete(context);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('编辑价格')),
                  PopupMenuItem(value: 'delete', child: Text('删除模型')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _PriceCell(
                  label: '缓存输入',
                  value: formatUnitPrice(pricing.cacheInput, currency),
                  highlight: const Color(0xFF2FCBAA),
                ),
              ),
              Expanded(
                child: _PriceCell(
                  label: '缓存写入',
                  value: formatUnitPrice(pricing.cacheWrite, currency),
                  highlight: const Color(0xFFB08CFF),
                ),
              ),
              Expanded(
                child: _PriceCell(
                  label: '输入',
                  value: formatUnitPrice(pricing.input, currency),
                  highlight: const Color(0xFF6C8CFF),
                ),
              ),
              Expanded(
                child: _PriceCell(
                  label: '输出',
                  value: formatUnitPrice(pricing.output, currency),
                  highlight: AppColors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Pill(
                      text: '${formatMultiplier(multiplier)} DS',
                      color: color,
                      icon: Icons.stacked_line_chart_rounded,
                    ),
                    Pill(
                      text: '峰时 ${formatMultiplier(model.peakMultiplier)}',
                      color: scheme.onSurface,
                      outlined: true,
                    ),
                    if (model.offPeakMultiplier != 1 ||
                        model.peakMultiplier != 1)
                      Pill(
                        text: '谷时 ${formatMultiplier(model.offPeakMultiplier)}',
                        color: scheme.primary,
                        outlined: true,
                      ),
                    if (model.priceMultiplier != 1)
                      Pill(
                        text: '倍率 ${formatMultiplier(model.priceMultiplier)}',
                        color: scheme.secondary,
                      ),
                    if (model.contextWindow != null)
                      Pill(
                        text: '上下文 ${formatTokens(model.contextWindow!)}',
                        color: scheme.primary,
                        outlined: true,
                      ),
                    if (model.longContextTier?.isActive ?? false)
                      Pill(
                        text: _longContextLabel(model.longContextTier!),
                        color: scheme.tertiary,
                        outlined: true,
                      ),
                    if (pricing.cacheWriteLong > 0)
                      Pill(
                        text:
                            '长时写入 ${formatUnitPrice(pricing.cacheWriteLong, currency)}',
                        color: const Color(0xFFB08CFF),
                        outlined: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '混合 ${formatUnitPrice(unit, currency)}/1M',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: 0.5),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (model.note.isNotEmpty) ...[
            const SizedBox(height: 11),
            Text(
              model.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.4,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _longContextLabel(LongContextTier tier) {
    final threshold = '≥${formatTokens(tier.threshold)}';
    if (tier.inputMultiplier == tier.outputMultiplier &&
        tier.outputMultiplier == tier.cacheMultiplier) {
      return '长上下文 $threshold · ${formatMultiplier(tier.inputMultiplier)}';
    }
    final parts = <String>[];
    if (tier.inputMultiplier != 1) {
      parts.add('输入 ${formatMultiplier(tier.inputMultiplier)}');
    }
    if (tier.outputMultiplier != 1) {
      parts.add('输出 ${formatMultiplier(tier.outputMultiplier)}');
    }
    if (tier.cacheMultiplier != 1) {
      parts.add('缓存 ${formatMultiplier(tier.cacheMultiplier)}');
    }
    return '长上下文 $threshold · ${parts.join(' / ')}';
  }

  void _confirmDelete(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('删除 ${model.name}？'),
        content: const Text('删除后混搭里的这个模型也会一并移除。内置模型可以从设置里恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () {
              state.removeModel(model.id);
              Navigator.of(dialogContext).pop();
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}

class _PriceCell extends StatelessWidget {
  final String label;
  final String value;
  final Color highlight;

  const _PriceCell({
    required this.label,
    required this.value,
    required this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: highlight,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: scheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class ModelEditorDialog extends StatefulWidget {
  final AppState state;
  final ModelSpec? model;

  const ModelEditorDialog({super.key, required this.state, this.model});

  @override
  State<ModelEditorDialog> createState() => _ModelEditorDialogState();
}

class _ModelEditorDialogState extends State<ModelEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _vendor;
  late final TextEditingController _note;
  late final TextEditingController _cnyCache;
  late final TextEditingController _cnyWrite;
  late final TextEditingController _cnyInput;
  late final TextEditingController _cnyOutput;
  late final TextEditingController _usdCache;
  late final TextEditingController _usdWrite;
  late final TextEditingController _usdInput;
  late final TextEditingController _usdOutput;
  late final TextEditingController _cnyWriteLong;
  late final TextEditingController _usdWriteLong;
  late final TextEditingController _longThreshold;
  late final TextEditingController _longInput;
  late final TextEditingController _longOutput;
  late final TextEditingController _longCache;
  late final TextEditingController _goAllowance;
  late final TextEditingController _goPlusAllowance;
  late final TextEditingController _contextWindow;
  late final TextEditingController _peak;
  late final TextEditingController _offPeak;
  late final TextEditingController _multiplier;
  late final TextEditingController _factor;
  late String _channelId;

  @override
  void initState() {
    super.initState();
    final model = widget.model;
    final cny = model?.cny ?? TokenPricing.zero;
    final usd = model?.usd ?? TokenPricing.zero;
    _name = TextEditingController(text: model?.name ?? '');
    _vendor = TextEditingController(text: model?.vendor ?? '');
    _note = TextEditingController(text: model?.note ?? '');
    _cnyCache = TextEditingController(text: _fmt(cny.cacheInput));
    _cnyWrite = TextEditingController(text: _fmt(cny.cacheWrite));
    _cnyInput = TextEditingController(text: _fmt(cny.input));
    _cnyOutput = TextEditingController(text: _fmt(cny.output));
    _usdCache = TextEditingController(text: _fmt(usd.cacheInput));
    _usdWrite = TextEditingController(text: _fmt(usd.cacheWrite));
    _usdInput = TextEditingController(text: _fmt(usd.input));
    _usdOutput = TextEditingController(text: _fmt(usd.output));
    _cnyWriteLong = TextEditingController(
      text: cny.cacheWriteLong > 0 ? _fmt(cny.cacheWriteLong) : '',
    );
    _usdWriteLong = TextEditingController(
      text: usd.cacheWriteLong > 0 ? _fmt(usd.cacheWriteLong) : '',
    );
    final tier = model?.longContextTier;
    _longThreshold = TextEditingController(
      text: tier != null && tier.threshold > 0 ? _fmt(tier.threshold) : '',
    );
    _longInput = TextEditingController(
      text: tier != null ? _fmtMultiplier(tier.inputMultiplier) : '1',
    );
    _longOutput = TextEditingController(
      text: tier != null ? _fmtMultiplier(tier.outputMultiplier) : '1',
    );
    _longCache = TextEditingController(
      text: tier != null ? _fmtMultiplier(tier.cacheMultiplier) : '1',
    );
    _goAllowance = TextEditingController(
      text: model?.goAllowance != null ? _fmt(model!.goAllowance!) : '',
    );
    _goPlusAllowance = TextEditingController(
      text: model?.goPlusAllowance != null ? _fmt(model!.goPlusAllowance!) : '',
    );
    _contextWindow = TextEditingController(
      text: model?.contextWindow != null ? _fmt(model!.contextWindow!) : '',
    );
    _channelId = widget.state.channelById(model?.channelId ?? '') != null
        ? model!.channelId
        : kDefaultChannelId;
    _peak = TextEditingController(
      text: _fmtMultiplier(model?.peakMultiplier ?? 2),
    );
    _offPeak = TextEditingController(
      text: _fmtMultiplier(model?.offPeakMultiplier ?? 1),
    );
    _multiplier = TextEditingController(
      text: _fmtMultiplier(model?.priceMultiplier ?? 1),
    );
    _factor = TextEditingController(text: '2');
  }

  String _fmt(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
  }

  String _fmtMultiplier(double value) {
    final text = value.toStringAsFixed(4);
    return text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  double _parse(TextEditingController controller) {
    final value = parseCompactNumber(controller.text) ?? 0;
    return value < 0 ? 0 : value;
  }

  double _parseMultiplier(TextEditingController controller) {
    final value = parseMultiplier(controller.text) ?? 1;
    return value.clamp(0.01, 100.0);
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _vendor,
      _note,
      _cnyCache,
      _cnyWrite,
      _cnyInput,
      _cnyOutput,
      _usdCache,
      _usdWrite,
      _usdInput,
      _usdOutput,
      _cnyWriteLong,
      _usdWriteLong,
      _longThreshold,
      _longInput,
      _longOutput,
      _longCache,
      _goAllowance,
      _goPlusAllowance,
      _contextWindow,
      _peak,
      _offPeak,
      _multiplier,
      _factor,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isNew = widget.model == null;
    final maxWidth = MediaQuery.sizeOf(context).width - 48;

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth.clamp(300, 560).toDouble(),
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isNew ? '添加模型' : '编辑模型',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: '模型名称 *'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _vendor,
                            decoration: const InputDecoration(labelText: '厂商'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _channelId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: '渠道'),
                            items: [
                              for (final channel in widget.state.channels)
                                DropdownMenuItem(
                                  value: channel.id,
                                  child: Text(
                                    channel.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) {
                              if (value != null) _channelId = value;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _priceField(
                            _multiplier,
                            '倍率',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(
                            _peak,
                            '峰时倍数',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(
                            _offPeak,
                            '谷时倍数',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '按 DeepSeek 倍率快速填写',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 74,
                          child: TextField(
                            controller: _factor,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: '价格倍数',
                              suffixText: '×',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 11,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _fillFromMultiplier,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          child: const Text('填充'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _SectionLabel(
                            title: '人民币价格',
                            trailing: '¥ / 百万 token',
                            color: scheme.secondary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _fillCnyFromUsd,
                          icon: const Icon(Icons.swap_vert_rounded, size: 15),
                          label: const Text('按汇率换算'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _priceField(_cnyCache, '缓存输入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_cnyWrite, '缓存写入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_cnyInput, '输入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_cnyOutput, '输出')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      title: '美元价格',
                      trailing: r'$ / 百万 token',
                      color: scheme.primary,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _priceField(_usdCache, '缓存输入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_usdWrite, '缓存写入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_usdInput, '输入')),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_usdOutput, '输出')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      title: '长时缓存写入',
                      trailing: '1h / 12h TTL',
                      color: const Color(0xFFB08CFF),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _priceField(_cnyWriteLong, '人民币 · 可留空'),
                        ),
                        const SizedBox(width: 6),
                        Expanded(child: _priceField(_usdWriteLong, '美元 · 可留空')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      title: '长上下文阶梯',
                      trailing: '达到阈值后整条请求按倍率计价',
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _priceField(
                            _longThreshold,
                            '输入阈值',
                            suffix: 'tokens',
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(
                            _longInput,
                            '输入',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(
                            _longOutput,
                            '输出',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(
                            _longCache,
                            '缓存',
                            suffix: '×',
                            allowFraction: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      title: '套餐额度',
                      trailing: 'USD / 月 · 可留空',
                      color: const Color(0xFF2FCBAA),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _priceField(_goAllowance, 'Go 额度')),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _priceField(_goPlusAllowance, 'Go Plus 额度'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _priceField(
                            _contextWindow,
                            '上下文窗口',
                            suffix: 'tokens',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _note,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: '备注',
                        hintText: '例如：1017 版本 / 官方价 / 估算',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              child: Row(
                children: [
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(isNew ? '添加' : '保存'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceField(
    TextEditingController controller,
    String label, {
    String? suffix,
    bool allowFraction = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: allowFraction
          ? TextInputType.text
          : const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
      ),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }

  String _fmtPrice(double value) {
    final text = value.toStringAsFixed(6);
    return text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  /// 用美元价格按设置里的汇率规则填写人民币价格。
  void _fillCnyFromUsd() {
    final rule = widget.state.exchange;
    setState(() {
      _cnyCache.text = _fmtPrice(rule.convert(_parse(_usdCache)));
      _cnyWrite.text = _fmtPrice(rule.convert(_parse(_usdWrite)));
      _cnyInput.text = _fmtPrice(rule.convert(_parse(_usdInput)));
      _cnyOutput.text = _fmtPrice(rule.convert(_parse(_usdOutput)));
      final longWrite = _parse(_usdWriteLong);
      if (longWrite > 0) {
        _cnyWriteLong.text = _fmtPrice(rule.convert(longWrite));
      }
    });
  }

  void _fillFromMultiplier() {
    final state = widget.state;
    final base =
        state.modelById(kBaseModelId) ??
        (state.models.isNotEmpty ? state.models.first : null);
    if (base == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('模型库里没有可作为基准的模型')));
      return;
    }
    final factor = (parseCompactNumber(_factor.text) ?? 2).clamp(0.01, 1000.0);
    setState(() {
      _cnyCache.text = _fmtPrice(base.cny.cacheInput * factor);
      _cnyWrite.text = _fmtPrice(base.cny.cacheWrite * factor);
      _cnyInput.text = _fmtPrice(base.cny.input * factor);
      _cnyOutput.text = _fmtPrice(base.cny.output * factor);
      _usdCache.text = _fmtPrice(base.usd.cacheInput * factor);
      _usdWrite.text = _fmtPrice(base.usd.cacheWrite * factor);
      _usdInput.text = _fmtPrice(base.usd.input * factor);
      _usdOutput.text = _fmtPrice(base.usd.output * factor);
      if (_name.text.trim().isEmpty) {
        _name.text = '自定义（${_fmt(factor)}× DS）';
      }
      if (_note.text.trim().isEmpty) {
        _note.text = '按 DeepSeek 有效单价 ${_fmt(factor)}× 估算';
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('先给模型起个名字')));
      return;
    }
    final peak = parseMultiplier(_peak.text) ?? 2;
    final longThreshold = parseCompactNumber(_longThreshold.text) ?? 0;
    final longInput = parseMultiplier(_longInput.text) ?? 1;
    final longOutput = parseMultiplier(_longOutput.text) ?? 1;
    final longCache = parseMultiplier(_longCache.text) ?? 1;
    final tier =
        longThreshold > 0 &&
            (longInput != 1 || longOutput != 1 || longCache != 1)
        ? LongContextTier(
            threshold: longThreshold,
            inputMultiplier: longInput,
            outputMultiplier: longOutput,
            cacheMultiplier: longCache,
          )
        : null;
    final goAllowance = parseCompactNumber(_goAllowance.text);
    final goPlusAllowance = parseCompactNumber(_goPlusAllowance.text);
    final contextWindow = parseCompactNumber(_contextWindow.text);
    final model = ModelSpec(
      id: widget.model?.id ?? widget.state.nextCustomId(),
      name: name,
      vendor: _vendor.text.trim(),
      channelId: _channelId,
      cny: TokenPricing(
        cacheInput: _parse(_cnyCache),
        cacheWrite: _parse(_cnyWrite),
        cacheWriteLong: _parse(_cnyWriteLong),
        input: _parse(_cnyInput),
        output: _parse(_cnyOutput),
      ),
      usd: TokenPricing(
        cacheInput: _parse(_usdCache),
        cacheWrite: _parse(_usdWrite),
        cacheWriteLong: _parse(_usdWriteLong),
        input: _parse(_usdInput),
        output: _parse(_usdOutput),
      ),
      peakMultiplier: peak < 1 ? 1 : peak,
      offPeakMultiplier: ((parseMultiplier(_offPeak.text) ?? 1).clamp(
        0.0,
        10.0,
      )),
      priceMultiplier: _parseMultiplier(_multiplier),
      longContextTier: tier,
      goAllowance: goAllowance != null && goAllowance > 0 ? goAllowance : null,
      goPlusAllowance: goPlusAllowance != null && goPlusAllowance > 0
          ? goPlusAllowance
          : null,
      contextWindow: contextWindow != null && contextWindow > 0
          ? contextWindow
          : null,
      note: _note.text.trim(),
      colorIndex: widget.model?.colorIndex ?? widget.state.nextColorIndex(),
      builtIn: widget.model?.builtIn ?? false,
      hidden: widget.model?.hidden ?? false,
    );
    widget.state.saveModel(model);
    Navigator.of(context).pop();
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;
  final String trailing;
  final Color color;

  const _SectionLabel({
    required this.title,
    required this.trailing,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const Spacer(),
        Text(
          trailing,
          style: TextStyle(
            fontSize: 10,
            color: Theme.of(context).colorScheme.onSurface
                .withValues(alpha: 0.38),
          ),
        ),
      ],
    );
  }
}
