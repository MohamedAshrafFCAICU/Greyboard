import 'package:grey_board/core/utils/arabic_number_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArabicNumberUtils', () {
    test('normalizeDigits converts Eastern Arabic digits ٠-٩ to ASCII 0-9', () {
      expect(ArabicNumberUtils.normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(ArabicNumberUtils.normalizeDigits('٩٠'), '90');
    });

    test('normalizeDigits converts Persian digits ۰-۹ to ASCII 0-9', () {
      expect(ArabicNumberUtils.normalizeDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
      expect(ArabicNumberUtils.normalizeDigits('۴۵۰'), '450');
    });

    test(
      'normalizeDigits handles Arabic decimal ٫ and thousands separators',
      () {
        expect(ArabicNumberUtils.normalizeDigits('٢٥٫٥'), '25.5');
        expect(ArabicNumberUtils.normalizeDigits('١٬٢٥٠٫٧٥'), '1250.75');
        expect(ArabicNumberUtils.normalizeDigits('1,500.25'), '1500.25');
        expect(ArabicNumberUtils.normalizeDigits('١2٣٫٥'), '123.5');
      },
    );

    test('tryParseInt parses Arabic, Persian, mixed, and Western integers', () {
      expect(ArabicNumberUtils.tryParseInt('٩٠'), 90);
      expect(ArabicNumberUtils.tryParseInt('۴۵۰'), 450);
      expect(ArabicNumberUtils.tryParseInt(' ٥٠٠ '), 500);
      expect(ArabicNumberUtils.tryParseInt('١٬٢٠٠'), 1200);
      expect(ArabicNumberUtils.tryParseInt('-١٥'), -15);
      expect(ArabicNumberUtils.tryParseInt('123'), 123);
    });

    test('tryParseInt rejects decimals, letters, null, and empty strings', () {
      expect(ArabicNumberUtils.tryParseInt('٢٥٫٥'), isNull);
      expect(ArabicNumberUtils.tryParseInt('25.5'), isNull);
      expect(ArabicNumberUtils.tryParseInt('abc'), isNull);
      expect(ArabicNumberUtils.tryParseInt(''), isNull);
      expect(ArabicNumberUtils.tryParseInt('   '), isNull);
      expect(ArabicNumberUtils.tryParseInt(null), isNull);
    });

    test('tryParseDouble parses Arabic, Persian, and Western decimals', () {
      expect(ArabicNumberUtils.tryParseDouble('٢٥٫٥'), 25.5);
      expect(ArabicNumberUtils.tryParseDouble('١٬٥٠٠٫٧٥'), 1500.75);
      expect(ArabicNumberUtils.tryParseDouble('۱۲٫۲۵'), 12.25);
      expect(ArabicNumberUtils.tryParseDouble('-١٢٫٥'), -12.5);
      expect(ArabicNumberUtils.tryParseDouble('٫٥'), 0.5);
      expect(ArabicNumberUtils.tryParseDouble(' 500.00 '), 500.0);
    });

    test('tryParseDouble rejects invalid, empty, or null inputs', () {
      expect(ArabicNumberUtils.tryParseDouble('abc'), isNull);
      expect(ArabicNumberUtils.tryParseDouble('.'), isNull);
      expect(ArabicNumberUtils.tryParseDouble('٫'), isNull);
      expect(ArabicNumberUtils.tryParseDouble(''), isNull);
      expect(ArabicNumberUtils.tryParseDouble(null), isNull);
    });

    test('normalizePhoneOrIdDigits converts Arabic/Persian digits while preserving phone punctuation', () {
      expect(
        ArabicNumberUtils.normalizePhoneOrIdDigits('+٢٠ ١٠١-٢٣٤(٥٦٧٨)'),
        '+20 101-234(5678)',
      );
      expect(
        ArabicNumberUtils.normalizePhoneOrIdDigits('۲۹۸۰۱۰۱۱۲۳۴۵۶۷'),
        '29801011234567',
      );
    });
  });
}
