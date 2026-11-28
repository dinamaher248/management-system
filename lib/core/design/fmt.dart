import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Number formatting with thousands separators (Western digits, as in the
/// client's Excel sheets).
class Fmt {
  Fmt._();

  static final NumberFormat _whole = NumberFormat('#,##0', 'en');
  static final NumberFormat _money2 = NumberFormat('#,##0.00', 'en');
  static final NumberFormat _qty = NumberFormat('#,##0.##', 'en');

  /// 270233.1 -> "270,233.10", 35000 -> "35,000".
  static String money(num v) {
    final r = (v * 100).round() / 100;
    return r == r.roundToDouble() ? _whole.format(r) : _money2.format(r);
  }

  /// 629.75 -> "629.75", 6 -> "6".
  static String qty(num v) => _qty.format(v);

  /// Parses text typed in a field that uses [ThousandsInputFormatter].
  static double? parse(String s) => double.tryParse(s.replaceAll(',', '').trim());
}

/// Live thousands separators while typing: 1234567.5 -> "1,234,567.5".
class ThousandsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(',', '');
    if (raw.isEmpty) return newValue.copyWith(text: '');
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(raw)) return oldValue;
    final parts = raw.split('.');
    var whole = parts[0].isEmpty ? '0' : parts[0];
    whole = whole.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    final text = parts.length > 1 ? '$whole.${parts[1]}' : whole;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
