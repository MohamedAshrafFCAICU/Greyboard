import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/auth/presentation/utils/auth_code_extractor.dart';

void main() {
  group('AuthCodeExtractor', () {
    test('extracts code query parameter from confirmation deep links', () {
      const url =
          'https://greyboard.com/confirm-email?code=1234567890abcdef1234567890abcdef';
      expect(
        AuthCodeExtractor.extract(url),
        equals('1234567890abcdef1234567890abcdef'),
      );
    });

    test('extracts GUID from direct backend confirmation URL path', () {
      const url =
          'https://api.greyboard.app/api/auth/confirm-email/12345678-90ab-cdef-1234-567890abcdef';
      expect(
        AuthCodeExtractor.extract(url),
        equals('12345678-90ab-cdef-1234-567890abcdef'),
      );
    });

    test('extracts embedded 32-char GUID from pasted dev email text', () {
      const raw =
          'Your confirmation code is: aabbccddeeff00112233445566778899.';
      expect(
        AuthCodeExtractor.extract(raw),
        equals('aabbccddeeff00112233445566778899'),
      );
    });

    test('preserves trimmed custom test code when not a URL or GUID', () {
      expect(
        AuthCodeExtractor.extract('  reset-abc-123  '),
        equals('reset-abc-123'),
      );
      expect(AuthCodeExtractor.extract('   '), isEmpty);
    });
  });
}
