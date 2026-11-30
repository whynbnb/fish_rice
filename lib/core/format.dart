import '../models/model_spec.dart';

/// 32.4K / 1.28M / 3.05B 这类 token 计数。
String formatTokens(double value) {
  if (!value.isFinite || value <= 0) return '0';
  if (value >= 1e12) return '${_trim(value / 1e12)}T';
  if (value >= 1e9) return '${_trim(value / 1e9)}B';
  if (value >= 1e6) return '${_trim(value / 1e6)}M';
  if (value >= 1e3) return '${_trim(value / 1e3)}K';
  return _trim(value);
}

/// 带千分位的完整 token 数字，用于明细。
String formatTokensExact(double value) {
  if (!value.isFinite || value <= 0) return '0';
  if (value >= 1e9) return '${_trim(value / 1e9, 3)}B';
  if (value >= 1e6) return '${_trim(value / 1e6, 2)}M';
  if (value >= 1e3) return '${_trim(value / 1e3, 1)}K';
  return number(value);
}

String number(double value, {int decimals = 0}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts.first;
  final negative = intPart.startsWith('-');
  final digits = negative ? intPart.substring(1) : intPart;
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  final result = '${negative ? '-' : ''}$buffer';
  return parts.length > 1 ? '$result.${parts[1]}' : result;
}

String formatMoney(double value, Currency currency, {bool compact = false}) {
  if (!value.isFinite) return '${currency.symbol}—';
  final symbol = currency.symbol;
  final negative = value < 0;
  final v = value.abs();
  if (compact) {
    if (v >= 1e9) return '${negative ? '-' : ''}$symbol${_trim(v / 1e9)}B';
    if (v >= 1e6) return '${negative ? '-' : ''}$symbol${_trim(v / 1e6)}M';
    if (v >= 1e4) return '${negative ? '-' : ''}$symbol${_trim(v / 1e3)}K';
  }
  final decimals = v > 0 && v < 0.01 ? 4 : 2;
  return '${negative ? '-' : ''}$symbol${number(v, decimals: decimals)}';
}

/// 单价（每百万 token）用小位数展示，避免 0.00 吞掉。
String formatUnitPrice(double value, Currency currency) {
  if (!value.isFinite) return '${currency.symbol}—';
  if (value == 0) return '${currency.symbol}0';
  final abs = value.abs();
  String body;
  if (abs >= 100) {
    body = number(value, decimals: 1);
  } else if (abs >= 1) {
    body = _trim(value, 2);
  } else if (abs >= 0.01) {
    body = _trim(value, 4);
  } else {
    body = _trim(value, 6);
  }
  return '${currency.symbol}$body';
}

String formatPercent(double ratio, {int decimals = 1}) {
  if (!ratio.isFinite) return '—';
  return '${_trim(ratio * 100, decimals)}%';
}

String formatMultiplier(double value) {
  if (!value.isFinite) return '—';
  return '${_trim(value, 2)}×';
}

String _trim(double value, [int decimals = 2]) {
  var s = value.toStringAsFixed(decimals);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
  }
  return s;
}
