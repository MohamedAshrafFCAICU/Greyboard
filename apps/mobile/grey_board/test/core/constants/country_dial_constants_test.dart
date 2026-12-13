import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/country_dial_constants.dart';
import 'package:grey_board/core/l10n/generated/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('CountryDialConstants', () {
    test(
      'contains CountryList.cs countries (197) and 27 dial-code presets',
      () {
        expect(CountryDialConstants.validCountries, hasLength(197));
        expect(CountryDialConstants.phoneDialCodes, hasLength(27));
      },
    );

    test('splitE164Phone handles known dial codes, unlisted dial codes, and Arabic numerals without dropping digits', () {
      final egypt = CountryDialConstants.splitE164Phone('+201012345678');
      expect(egypt.dialCode, equals('+20'));
      expect(egypt.localNumber, equals('1012345678'));
      expect(egypt.isKnownDialCode, isTrue);

      final ksa = CountryDialConstants.splitE164Phone('+966501234567');
      expect(ksa.dialCode, equals('+966'));
      expect(ksa.localNumber, equals('501234567'));
      expect(ksa.isKnownDialCode, isTrue);

      // Unlisted dial code (+351 Portugal) keeps all digits intact without throwing.
      final unlisted = CountryDialConstants.splitE164Phone('+351912345678');
      expect(unlisted.dialCode, isEmpty);
      expect(unlisted.localNumber, equals('+351912345678'));
      expect(unlisted.isKnownDialCode, isFalse);

      // Round-trip preserves unlisted E.164 intact.
      expect(
        CountryDialConstants.buildNormalizedFullPhone(
          dialCode: unlisted.dialCode,
          rawLocalPhone: unlisted.localNumber,
        ),
        equals('+351912345678'),
      );

      // Arabic-Indic digits normalize cleanly.
      final arabic = CountryDialConstants.splitE164Phone('+٢٠١٠١٢٣٤٥٦٧٨');
      expect(arabic.dialCode, equals('+20'));
      expect(arabic.localNumber, equals('1012345678'));
    });

    test('buildNormalizedFullPhone returns null when local phone is blank and strips leading 0 otherwise', () {
      expect(
        CountryDialConstants.buildNormalizedFullPhone(
          dialCode: '+20',
          rawLocalPhone: '   ',
        ),
        isNull,
      );
      expect(
        CountryDialConstants.buildNormalizedFullPhone(
          dialCode: '+20',
          rawLocalPhone: '01012345678',
        ),
        equals('+201012345678'),
      );
    });

    test('validateOptionalTitle allows up to 100 chars', () {
      expect(
        CountryDialConstants.validateOptionalTitle('Dr.' * 10, l10n: l10n),
        isNull,
      );
      expect(
        CountryDialConstants.validateOptionalTitle('A' * 101, l10n: l10n),
        isNotNull,
      );
    });

    test('validateDateOfBirth enforces 13..120 year bounds', () {
      final now = DateTime.now().toUtc();
      expect(
        CountryDialConstants.validateDateOfBirth(
          DateTime(now.year - 22, now.month, now.day),
          l10n: l10n,
        ),
        isNull,
      );
      expect(
        CountryDialConstants.validateDateOfBirth(
          DateTime(now.year - 10, now.month, now.day),
          l10n: l10n,
        ),
        equals(l10n.validationDobTooYoung),
      );
      expect(
        CountryDialConstants.validateDateOfBirth(
          DateTime(now.year - 125, 1, 1),
          l10n: l10n,
        ),
        equals(l10n.validationDobInvalidRange),
      );
    });
  });
}
