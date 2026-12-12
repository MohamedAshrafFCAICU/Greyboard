/// Pure Dart utilities for normalizing and parsing Eastern Arabic (`٠-٩`),
/// Persian (`۰-۹`), and Western (`0-9`) numerals and decimal separators.
class ArabicNumberUtils {
  const ArabicNumberUtils._();

  static const int _arabicIndicZero = 0x0660; // ٠
  static const int _arabicIndicNine = 0x0669; // ٩
  static const int _persianZero = 0x06F0; // ۰
  static const int _persianNine = 0x06F9; // ۹
  static const int _arabicDecimalSeparator = 0x066B; // ٫
  static const int _arabicThousandsSeparator = 0x066C; // ٬

  /// Converts a single UTF-16 code unit representing an Eastern Arabic or
  /// Persian digit into its ASCII digit code unit, or returns null if not
  /// a non-ASCII numeral.
  static int? mapNonAsciiDigitCodeUnit(int codeUnit) {
    if (codeUnit >= _arabicIndicZero && codeUnit <= _arabicIndicNine) {
      return 0x30 + (codeUnit - _arabicIndicZero);
    }
    if (codeUnit >= _persianZero && codeUnit <= _persianNine) {
      return 0x30 + (codeUnit - _persianZero);
    }
    return null;
  }

  /// Normalizes a numeric string by converting Eastern Arabic (`٠-٩`) and
  /// Persian (`۰-۹`) digits to ASCII (`0-9`), Arabic decimal separator (`٫`)
  /// to `.`, and stripping grouping separators (`٬` and `,`).
  static String normalizeDigits(String input) {
    if (input.isEmpty) return input;
    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      final mappedDigit = mapNonAsciiDigitCodeUnit(codeUnit);
      if (mappedDigit != null) {
        buffer.writeCharCode(mappedDigit);
      } else if (codeUnit == _arabicDecimalSeparator) {
        buffer.write('.');
      } else if (codeUnit == _arabicThousandsSeparator || codeUnit == 0x2C) {
        // Skip thousands grouping separators (٬ and ,).
        continue;
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }

  /// Normalizes Eastern Arabic (`٠-٩`) and Persian (`۰-۹`) digits to ASCII
  /// (`0-9`) while preserving phone/ID punctuation (`+`, `-`, spaces, `(`, `)`).
  static String normalizePhoneOrIdDigits(String input) {
    if (input.isEmpty) return input;
    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      final mappedDigit = mapNonAsciiDigitCodeUnit(codeUnit);
      if (mappedDigit != null) {
        buffer.writeCharCode(mappedDigit);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }

  /// Parses [input] as an [int] after normalizing Arabic/Persian digits and
  /// stripping grouping separators. Returns `null` for empty, decimal, or
  /// invalid inputs.
  static int? tryParseInt(String? input) {
    if (input == null) return null;
    final normalized = normalizeDigits(input).trim();
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  /// Parses [input] as a [double] after normalizing Arabic/Persian digits,
  /// Arabic decimal separator (`٫`), and grouping separators. Returns `null`
  /// for empty or invalid inputs.
  static double? tryParseDouble(String? input) {
    if (input == null) return null;
    final normalized = normalizeDigits(input).trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }
}
