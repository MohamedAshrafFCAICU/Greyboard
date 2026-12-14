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
      expect(
        AuthCodeExtractor.isGuid('1234567890abcdef1234567890abcdef'),
        isTrue,
      );
    });

    test('extracts GUID from direct backend confirmation URL path', () {
      const url =
          'https://api.greyboard.app/api/auth/confirm-email/12345678-90ab-cdef-1234-567890abcdef';
      expect(
        AuthCodeExtractor.extract(url),
        equals('12345678-90ab-cdef-1234-567890abcdef'),
      );
      expect(
        AuthCodeExtractor.isGuid('12345678-90ab-cdef-1234-567890abcdef'),
        isTrue,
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

    test('extractSixDigitOtp prioritizes labeled Code/OTP over GUID digits in DEV-OTP logs', () {
      const devOtpLog =
          '[DEV-OTP] Type=EmailConfirmation | To=u@fcai.edu.eg | Code=482910 | Link=http://localhost:5112/confirm-email?code=1234567890abcdef1234567890abcdef';
      expect(AuthCodeExtractor.extractSixDigitOtp(devOtpLog), equals('482910'));
      expect(
        AuthCodeExtractor.extractSixDigitOtp('Your OTP: 904215 is ready'),
        equals('904215'),
      );
    });

    test('extractSixDigitOtp normalizes Eastern Arabic & Persian digits and matches standalone 6-digit fallback', () {
      expect(
        AuthCodeExtractor.extractSixDigitOtp('  ٤٨٢٩١٠  '),
        equals('482910'),
      );
      expect(AuthCodeExtractor.extractSixDigitOtp('۰۱۲۳۴۵'), equals('012345'));
      expect(
        AuthCodeExtractor.extractSixDigitOtp(
          'Use verification number 739104 within 15 minutes.',
        ),
        equals('739104'),
      );
      expect(AuthCodeExtractor.isSixDigitOtp('٤٨٢٩١٠'), isTrue);
      expect(AuthCodeExtractor.isSixDigitOtp('12345'), isFalse);
      expect(AuthCodeExtractor.extractSixDigitOtp('1234567'), isNull);
    });
  });
}
