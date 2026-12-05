import 'package:material_ui/material_ui.dart';

import 'common.dart';

import '../../models/model_spec.dart';

double? parseCompactNumber(String raw) {
  var s = raw.trim().toLowerCase().replaceAll(',', '').replaceAll(' ', '');
  s = s.replaceAll('tokens', '');
  if (s.isEmpty) return null;
  final factor = <String, double>{
    'k': 1e3,
    'm': 1e6,
    'b': 1e9,
    't': 1e12,
  };
  var multiplier = 1.0;
  final suffix = s.isEmpty ? '' : s[s.length - 1];
  if (factor.containsKey(suffix)) {
    multiplier = factor[suffix]!;
    s = s.substring(0, s.length - 1);
  }
  final value = double.tryParse(s);
  return value == null ? null : value * multiplier;
}

/// 解析倍率输入，支持小数、整数和分数：
/// `0.8`、`2`、`3/4`、`1 1/2` 都会换算成一个小数。
double? parseMultiplier(String raw) {
  final s = raw
      .trim()
      .replaceAll('×', '')
      .replaceAll('x', '')
      .replaceAll('X', '')
      .replaceAll('／', '/');
  if (s.isEmpty) return null;

  final mixed = RegExp(r'^([+-]?\d+)\s+(\d+)\s*/\s*(\d+)$').firstMatch(s);
  if (mixed != null) {
    final whole = double.parse(mixed.group(1)!);
    final numerator = double.parse(mixed.group(2)!);
    final denominator = double.parse(mixed.group(3)!);
    if (denominator == 0) return null;
    return whole < 0
        ? whole - numerator / denominator
        : whole + numerator / denominator;
  }

  if (s.contains('/')) {
    final parts = s.split('/');
    if (parts.length != 2) return null;
    final numerator = parseCompactNumber(parts[0]);
    final denominator = parseCompactNumber(parts[1]);
    if (numerator == null || denominator == null || denominator == 0) {
      return null;
    }
    return numerator / denominator;
  }

  return parseCompactNumber(s);
}

String compactInput(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toString();
}

class MoneyField extends StatefulWidget {
  final double value;
  final Currency currency;
  final ValueChanged<double> onChanged;
  final String? hint;
  final double fontSize;

  const MoneyField({
    super.key,
    required this.value,
    required this.currency,
    required this.onChanged,
    this.hint,
    this.fontSize = 30,
  });

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: compactInput(widget.value));
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus) _syncFromModel();
    });
  }

  @override
  void didUpdateWidget(covariant MoneyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _syncFromModel();
  }

  void _syncFromModel() {
    final text = compactInput(widget.value);
    if (_controller.text != text) {
      _controller.text = text;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      focusNode: _focus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: widget.hint ?? '0',
        prefixText: widget.currency.symbol,
        prefixStyle: TextStyle(
          fontSize: widget.fontSize * 0.68,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface.withValues(alpha: 0.42),
        ),
        suffixText: widget.currency.code,
        suffixStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface.withValues(alpha: 0.35),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      onChanged: (text) {
        final value = parseCompactNumber(text);
        if (value != null && value >= 0) widget.onChanged(value);
      },
    );
  }
}

class TokenField extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final String label;
  final String? suffix;
  final IconData? icon;

  const TokenField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.suffix = 'tokens',
    this.icon,
  });

  @override
  State<TokenField> createState() => _TokenFieldState();
}

class _TokenFieldState extends State<TokenField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: compactInput(widget.value));
    _focus = FocusNode();
    _focus.addListener(() {
      if (!_focus.hasFocus) _syncFromModel();
    });
  }

  @override
  void didUpdateWidget(covariant TokenField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _syncFromModel();
  }

  void _syncFromModel() {
    final text = compactInput(widget.value);
    if (_controller.text != text) {
      _controller.text = text;
      _controller.selection =
          TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      keyboardType: TextInputType.text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: widget.suffix,
        suffixStyle: const TextStyle(fontSize: 11),
        prefixIcon:
            widget.icon == null ? null : Icon(widget.icon, size: 18),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      ),
      onChanged: (text) {
        final value = parseCompactNumber(text);
        if (value != null && value >= 0) widget.onChanged(value);
      },
    );
  }
}

class LabeledSlider extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String? hint;
  final String? info;
  final int? divisions;

  const LabeledSlider({
    super.key,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.hint,
    this.info,
    this.divisions,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            if (info != null) InfoHint(message: info!),
            const SizedBox(width: 4),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
        if (hint != null)
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
          ),
      ],
    );
  }
}

class QuickAmount extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const QuickAmount({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.14)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? scheme.primary
                : scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}
