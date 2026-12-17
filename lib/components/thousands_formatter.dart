import 'package:flutter/services.dart';
import 'package:warunika/core/utils/thousands.dart';

class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter({this.maxDigits = 9});

  final int maxDigits;

  static final _nonDigit = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(_nonDigit, '');
    if (digits.isEmpty) return const TextEditingValue();
    if (digits.length > maxDigits) return oldValue;

    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final formatted = formatThousands(int.parse(digits));

    final end = newValue.selection.end < 0
        ? newValue.text.length
        : newValue.selection.end.clamp(0, newValue.text.length);
    var digitsLeft = newValue.text
        .substring(0, end)
        .replaceAll(_nonDigit, '')
        .length;

    var cursor = 0;
    while (cursor < formatted.length && digitsLeft > 0) {
      if (formatted[cursor] != '.') digitsLeft--;
      cursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
