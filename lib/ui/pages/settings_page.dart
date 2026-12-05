import 'package:material_ui/material_ui.dart';

import '../../data/default_models.dart';
import '../../models/exchange_rule.dart';
import '../../models/model_spec.dart';
import '../../state/app_state.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/inputs.dart';

class SettingsPage extends StatelessWidget {
  final AppState state;

  const SettingsPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AppearanceCard(state: state),
        const SizedBox(height: 16),
        _ExchangeCard(state: state),
        const SizedBox(height: 16),
        _PreferenceCard(state: state),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DataCard(state: state),
        const SizedBox(height: 16),
        const _AboutCard(),
        const SizedBox(height: 16),
        const _FormulaCard(),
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
              Row(
                children: [
                  Text(
                    '设置',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          fontSize:
                              MediaQuery.sizeOf(context).width > 700 ? 32 : 27,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                        ),
                  ),
                  const InfoHint(
                    message: '价格、预算、混搭和主题都只保存在本机，不会上传。',
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
                left,
                const SizedBox(height: 16),
                right,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  final AppState state;

  const _AppearanceCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '外观'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_rounded, size: 16),
                  label: Text('跟随系统'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_rounded, size: 16),
                  label: Text('浅色'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_rounded, size: 16),
                  label: Text('深色'),
                ),
              ],
              selected: {state.themeMode},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  state.setThemeMode(selection.first),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  final AppState state;

  const _PreferenceCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '默认币种',
            hint: '价格库会按币种切换；人民币价由美元价按上面的汇率规则换算。',
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<Currency>(
              segments: const [
                ButtonSegment(
                  value: Currency.usd,
                  label: Text('美元 USD'),
                ),
                ButtonSegment(
                  value: Currency.cny,
                  label: Text('人民币 CNY'),
                ),
              ],
              selected: {state.currency},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  state.setCurrency(selection.first),
            ),
          ),

        ],
      ),
    );
  }
}

class _ExchangeCard extends StatefulWidget {
  final AppState state;

  const _ExchangeCard({required this.state});

  @override
  State<_ExchangeCard> createState() => _ExchangeCardState();
}

class _ExchangeCardState extends State<_ExchangeCard> {
  late final TextEditingController _rate;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _rate = TextEditingController(text: _fmt(widget.state.exchange.rate));
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus) _sync();
    });
  }

  @override
  void didUpdateWidget(covariant _ExchangeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _sync();
  }

  @override
  void dispose() {
    _rate.dispose();
    _focus.dispose();
    super.dispose();
  }

  String _fmt(double value) {
    final text = value.toStringAsFixed(4);
    return text
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String _fmtFixed(double value, int decimals) {
    final text = value.toStringAsFixed(decimals);
    if (!text.contains('.')) return text;
    return text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  String _presetLabel(double preset) {
    if ((preset - 6.6667).abs() < 0.00001) return 'DS Flash 6.67';
    if ((preset - ExchangeRule.deepSeekAnchor).abs() < 0.00001) {
      return 'DeepSeek 中值 6.70';
    }
    if ((preset - 6.8182).abs() < 0.00001) return 'DS Pro 6.82';
    return '市场 7.20';
  }

  void _sync() {
    final text = _fmt(widget.state.exchange.rate);
    if (_rate.text != text) {
      _rate.text = text;
      _rate.selection = TextSelection.collapsed(offset: text.length);
    }
  }

  void _applyRate(double rate) {
    widget.state.setExchangeRate(rate);
    _rate.text = _fmt(rate);
    _rate.selection = TextSelection.collapsed(offset: _rate.text.length);
    setState(() {});
  }

  void _applyToModels() {
    final count = widget.state.applyExchangeToModels();
    final rate = _fmt(widget.state.exchange.rate);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已按 1 USD = $rate CNY 重算 $count 个模型'),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rule = widget.state.exchange;
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '汇率换算',
            hint: '人民币价格 = 美元价格 × 汇率。默认取 DeepSeek 官方价锚点，也可以换成自己的规则。',
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _rate,
                  focusNode: _focus,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '1 USD 可兑换',
                    suffixText: 'CNY',
                    isDense: true,
                  ),
                  onChanged: (text) {
                    final value = parseCompactNumber(text);
                    if (value != null && value > 0) {
                      widget.state.setExchangeRate(value);
                      setState(() {});
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.tonalIcon(
                  onPressed: _applyToModels,
                  icon: const Icon(Icons.calculate_rounded, size: 17),
                  label: const Text('重算'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final preset in ExchangeRule.presets)
                ChoiceChip(
                  label: Text(_presetLabel(preset)),
                  selected: (rule.rate - preset).abs() < 0.00001,
                  selectedColor: scheme.primary.withValues(alpha: 0.16),
                  onSelected: (_) => _applyRate(preset),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '取整精度',
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(width: 10),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 2, label: Text('2 位')),
                  ButtonSegment(value: 3, label: Text('3 位')),
                  ButtonSegment(value: 4, label: Text('4 位')),
                ],
                selected: {rule.decimals},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  widget.state.setExchangeDecimals(selection.first);
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '示例：\$0.15 × ${_fmt(rule.rate)} = '
            '¥${_fmtFixed(rule.convert(0.15), rule.decimals)}',
            style: TextStyle(
              fontSize: 11,
              fontFamily: 'monospace',
              color: scheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '重算会用当前美元价覆盖所有模型的人民币价，手动改过的人民币价也会被覆盖。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: scheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  final AppState state;

  const _DataCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '数据',
            hint: '模型价格和预算方案保存在本地，卸载应用会一并清除。',
          ),
          const SizedBox(height: 14),
          _ActionRow(
            icon: Icons.restore_rounded,
            title: '恢复默认模型库',
            subtitle: '重新载入内置价格（快照 $kCatalogSnapshot），并清空当前混搭',
            onTap: () => _confirm(
              context,
              title: '恢复默认模型库？',
              message: '自定义模型会被移除，预算和调用画像保持不变。',
              actionLabel: '恢复',
              onConfirm: state.resetCatalog,
            ),
          ),
          Divider(
            height: 20,
            color: scheme.outlineVariant.withValues(alpha: 0.4),
          ),
          _ActionRow(
            icon: Icons.delete_sweep_outlined,
            title: '重置全部设置',
            subtitle: '模型库、预算、混搭、主题全部回到初始状态',
            color: scheme.error,
            onTap: () => _confirm(
              context,
              title: '重置全部设置？',
              message: '这个操作会清空本机保存的所有 fish_rice 数据。',
              actionLabel: '重置',
              onConfirm: state.resetAll,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) onConfirm();
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? color;

  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tone = color ?? scheme.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 17, color: tone),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: scheme.onSurface.withValues(alpha: 0.42),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: scheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FishRiceMark(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'fish_rice',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'v1.0.0 · token / coding plan 用量计算器',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '大肥鱼是 DeepSeek 的拟人形象，米饭是 token。'
            'fish_rice 帮你把预算换算成能吃的米饭粒数，顺便看看缓存和峰谷到底省了多少。',
            style: TextStyle(
              fontSize: 12,
              height: 1.6,
              color: scheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: const [
              Pill(text: 'macOS', icon: Icons.laptop_mac_rounded),
              Pill(text: 'Windows', icon: Icons.desktop_windows_rounded),
              Pill(text: 'Android', icon: Icons.android_rounded),
              Pill(text: 'Web', outlined: true),
              Pill(text: 'Linux', outlined: true),
              Pill(text: 'iOS', outlined: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormulaCard extends StatelessWidget {
  const _FormulaCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: '怎么算的',
            hint: '所有结果都由下面的公式直接计算，没有隐藏系数。',
          ),
          const SizedBox(height: 14),
          _FormulaLine(
            label: '输入有效单价',
            formula: 'cache × p_cache + (1 - cache) × p_in',
          ),
          _FormulaLine(
            label: '每条请求成本',
            formula: '(in × 输入有效单价 + out × p_out) / 1M',
          ),
          _FormulaLine(
            label: '可用 token',
            formula: '预算 ÷ 混合单价 × 1M',
          ),
          _FormulaLine(
            label: '倍率',
            formula: '模型混合单价 ÷ DeepSeek 混合单价',
            last: true,
          ),
          const SizedBox(height: 6),
          Text(
            '峰时价格 = 平时价格 × 峰时倍数，再按峰时占比加权。混搭时预算或用量按权重归一化分配。',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.5,
              color: scheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormulaLine extends StatelessWidget {
  final String label;
  final String formula;
  final bool last;

  const _FormulaLine({
    required this.label,
    required this.formula,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface.withValues(alpha: 0.45),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              formula,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: scheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
