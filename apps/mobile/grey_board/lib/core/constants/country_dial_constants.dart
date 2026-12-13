import '../l10n/generated/app_localizations.dart';
import '../utils/arabic_number_utils.dart';

class PhoneDialCodeOption {
  final String dialCode;
  final String isoCode;

  const PhoneDialCodeOption(this.dialCode, this.isoCode);

  String get displayLabel =>
      dialCode.isEmpty ? isoCode : '\u2066$dialCode\u2069 $isoCode';
}

/// Parsed representation of a stored E.164 / international phone number.
class SplitPhoneNumber {
  /// Matched dial code from [CountryDialConstants.phoneDialCodes], or `''`
  /// when the stored number uses an unlisted `+` country prefix.
  final String dialCode;
  final String localNumber;
  final bool isKnownDialCode;

  const SplitPhoneNumber({
    required this.dialCode,
    required this.localNumber,
    required this.isKnownDialCode,
  });
}

/// Canonical 194-country list, 27 dial-code presets, and shared form validators
/// aligned with `FCAI.Greyboard.API` (`CountryList.cs`,
/// `RegisterUserRequestValidator.cs`, `CompleteProfileRequestValidator.cs`,
/// and `UpdateUserProfileRequestValidator.cs`).
class CountryDialConstants {
  const CountryDialConstants._();

  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _localPhoneDigitsPattern = RegExp(r'^\d{6,14}$');
  static final RegExp _internationalPhonePattern = RegExp(r'^\+[1-9]\d{6,14}$');

  static const List<PhoneDialCodeOption> phoneDialCodes = [
    PhoneDialCodeOption('+20', 'EG'),
    PhoneDialCodeOption('+1', 'US/CA'),
    PhoneDialCodeOption('+44', 'GB'),
    PhoneDialCodeOption('+966', 'SA'),
    PhoneDialCodeOption('+971', 'AE'),
    PhoneDialCodeOption('+974', 'QA'),
    PhoneDialCodeOption('+965', 'KW'),
    PhoneDialCodeOption('+962', 'JO'),
    PhoneDialCodeOption('+961', 'LB'),
    PhoneDialCodeOption('+970', 'PS'),
    PhoneDialCodeOption('+212', 'MA'),
    PhoneDialCodeOption('+216', 'TN'),
    PhoneDialCodeOption('+213', 'DZ'),
    PhoneDialCodeOption('+49', 'DE'),
    PhoneDialCodeOption('+33', 'FR'),
    PhoneDialCodeOption('+39', 'IT'),
    PhoneDialCodeOption('+34', 'ES'),
    PhoneDialCodeOption('+90', 'TR'),
    PhoneDialCodeOption('+92', 'PK'),
    PhoneDialCodeOption('+91', 'IN'),
    PhoneDialCodeOption('+86', 'CN'),
    PhoneDialCodeOption('+81', 'JP'),
    PhoneDialCodeOption('+82', 'KR'),
    PhoneDialCodeOption('+55', 'BR'),
    PhoneDialCodeOption('+52', 'MX'),
    PhoneDialCodeOption('+61', 'AU'),
    PhoneDialCodeOption('+7', 'RU'),
  ];

  /// Complete 194-country list matching backend `CountryList.ValidCountries`.
  static const List<String> validCountries = [
    'Afghanistan',
    'Albania',
    'Algeria',
    'Andorra',
    'Angola',
    'Antigua and Barbuda',
    'Argentina',
    'Armenia',
    'Australia',
    'Austria',
    'Azerbaijan',
    'Bahamas',
    'Bahrain',
    'Bangladesh',
    'Barbados',
    'Belarus',
    'Belgium',
    'Belize',
    'Benin',
    'Bhutan',
    'Bolivia',
    'Bosnia and Herzegovina',
    'Botswana',
    'Brazil',
    'Brunei',
    'Bulgaria',
    'Burkina Faso',
    'Burundi',
    'Cabo Verde',
    'Cambodia',
    'Cameroon',
    'Canada',
    'Central African Republic',
    'Chad',
    'Chile',
    'China',
    'Colombia',
    'Comoros',
    'Congo',
    'Costa Rica',
    'Croatia',
    'Cuba',
    'Cyprus',
    'Czech Republic',
    'Democratic Republic of the Congo',
    'Denmark',
    'Djibouti',
    'Dominica',
    'Dominican Republic',
    'East Timor',
    'Ecuador',
    'Egypt',
    'El Salvador',
    'Equatorial Guinea',
    'Eritrea',
    'Estonia',
    'Eswatini',
    'Ethiopia',
    'Fiji',
    'Finland',
    'France',
    'Gabon',
    'Gambia',
    'Georgia',
    'Germany',
    'Ghana',
    'Greece',
    'Grenada',
    'Guatemala',
    'Guinea',
    'Guinea-Bissau',
    'Guyana',
    'Haiti',
    'Honduras',
    'Hungary',
    'Iceland',
    'India',
    'Indonesia',
    'Iran',
    'Iraq',
    'Ireland',
    'Israel',
    'Italy',
    'Ivory Coast',
    'Jamaica',
    'Japan',
    'Jordan',
    'Kazakhstan',
    'Kenya',
    'Kiribati',
    'Kosovo',
    'Kuwait',
    'Kyrgyzstan',
    'Laos',
    'Latvia',
    'Lebanon',
    'Lesotho',
    'Liberia',
    'Libya',
    'Liechtenstein',
    'Lithuania',
    'Luxembourg',
    'Madagascar',
    'Malawi',
    'Malaysia',
    'Maldives',
    'Mali',
    'Malta',
    'Marshall Islands',
    'Mauritania',
    'Mauritius',
    'Mexico',
    'Micronesia',
    'Moldova',
    'Monaco',
    'Mongolia',
    'Montenegro',
    'Morocco',
    'Mozambique',
    'Myanmar',
    'Namibia',
    'Nauru',
    'Nepal',
    'Netherlands',
    'New Zealand',
    'Nicaragua',
    'Niger',
    'Nigeria',
    'North Korea',
    'North Macedonia',
    'Norway',
    'Oman',
    'Pakistan',
    'Palau',
    'Palestine',
    'Panama',
    'Papua New Guinea',
    'Paraguay',
    'Peru',
    'Philippines',
    'Poland',
    'Portugal',
    'Qatar',
    'Romania',
    'Russia',
    'Rwanda',
    'Saint Kitts and Nevis',
    'Saint Lucia',
    'Saint Vincent and the Grenadines',
    'Samoa',
    'San Marino',
    'Sao Tome and Principe',
    'Saudi Arabia',
    'Senegal',
    'Serbia',
    'Seychelles',
    'Sierra Leone',
    'Singapore',
    'Slovakia',
    'Slovenia',
    'Solomon Islands',
    'Somalia',
    'South Africa',
    'South Korea',
    'South Sudan',
    'Spain',
    'Sri Lanka',
    'Sudan',
    'Suriname',
    'Sweden',
    'Switzerland',
    'Syria',
    'Taiwan',
    'Tajikistan',
    'Tanzania',
    'Thailand',
    'Togo',
    'Tonga',
    'Trinidad and Tobago',
    'Tunisia',
    'Turkey',
    'Turkmenistan',
    'Tuvalu',
    'Uganda',
    'Ukraine',
    'United Arab Emirates',
    'United Kingdom',
    'United States',
    'Uruguay',
    'Uzbekistan',
    'Vanuatu',
    'Vatican City',
    'Venezuela',
    'Vietnam',
    'Yemen',
    'Zambia',
    'Zimbabwe',
  ];

  static String? validateName(
    String? value, {
    required bool isFirstName,
    required AppLocalizations l10n,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isFirstName
          ? l10n.validationFirstNameRequired
          : l10n.validationLastNameRequired;
    }
    if (trimmed.length > 100) {
      return l10n.validationNameMax;
    }
    return null;
  }

  static String? validateOptionalTitle(
    String? value, {
    required AppLocalizations l10n,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length > 100) {
      return l10n.validationNameMax;
    }
    return null;
  }

  static String? validateEmail(
    String? value, {
    required AppLocalizations l10n,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return l10n.validationEmailRequired;
    if (!_emailPattern.hasMatch(trimmed)) return l10n.validationEmailInvalid;
    return null;
  }

  static String? validateOptionalPhone(
    String? value, {
    required AppLocalizations l10n,
    bool allowFullInternational = false,
  }) {
    final normalized = ArabicNumberUtils.normalizePhoneOrIdDigits(value ?? '')
        .trim();
    if (normalized.isEmpty) return null;
    final compact = normalized.replaceAll(RegExp(r'[\s\-()]'), '');
    if (compact.isEmpty) return null;

    if (allowFullInternational && compact.startsWith('+')) {
      if (!_internationalPhonePattern.hasMatch(compact)) {
        return l10n.validationPhoneInvalid;
      }
      return null;
    }

    if (!_localPhoneDigitsPattern.hasMatch(compact)) {
      return l10n.validationPhoneInvalid;
    }
    return null;
  }

  static String? buildNormalizedFullPhone({
    required String dialCode,
    required String rawLocalPhone,
  }) {
    final normalized = ArabicNumberUtils.normalizePhoneOrIdDigits(rawLocalPhone)
        .trim()
        .replaceAll(RegExp(r'[\s\-()]'), '');
    if (normalized.isEmpty) return null;

    // Preserve a full E.164 number directly when the stored dial code was
    // outside the 27-entry dropdown or pasted with a `+` prefix.
    if (normalized.startsWith('+') || dialCode.trim().isEmpty) {
      return normalized.startsWith('+') ? normalized : '+$normalized';
    }

    final cleanLocal = normalized.startsWith('0')
        ? normalized.substring(1)
        : normalized;
    if (cleanLocal.isEmpty) return null;
    return '${dialCode.trim()}$cleanLocal';
  }

  /// Splits a stored E.164 or local phone string into `(dialCode, localNumber)`
  /// without throwing or dropping digits when the prefix is outside
  /// [phoneDialCodes].
  static SplitPhoneNumber splitE164Phone(
    String? raw, {
    String fallbackDialCode = '+20',
  }) {
    final normalized = ArabicNumberUtils.normalizePhoneOrIdDigits(raw ?? '')
        .trim()
        .replaceAll(RegExp(r'[\s\-()]'), '');
    if (normalized.isEmpty) {
      return SplitPhoneNumber(
        dialCode: fallbackDialCode,
        localNumber: '',
        isKnownDialCode: true,
      );
    }

    if (normalized.startsWith('+')) {
      final sorted = List<PhoneDialCodeOption>.of(phoneDialCodes)
        ..sort((a, b) => b.dialCode.length.compareTo(a.dialCode.length));
      for (final option in sorted) {
        if (normalized.startsWith(option.dialCode)) {
          final rest = normalized.substring(option.dialCode.length);
          return SplitPhoneNumber(
            dialCode: option.dialCode,
            localNumber: rest,
            isKnownDialCode: true,
          );
        }
      }

      // Unlisted international prefix (e.g. +351...): preserve every digit.
      return SplitPhoneNumber(
        dialCode: '',
        localNumber: normalized,
        isKnownDialCode: false,
      );
    }

    return SplitPhoneNumber(
      dialCode: fallbackDialCode,
      localNumber: normalized,
      isKnownDialCode: true,
    );
  }

  static String? validateDateOfBirth(
    DateTime? dob, {
    required AppLocalizations l10n,
  }) {
    if (dob == null) return l10n.validationDobRequired;
    final now = DateTime.now().toUtc();
    final minAllowedYear = now.year - 120;
    final effectiveMinYear = minAllowedYear < 1900 ? 1900 : minAllowedYear;
    if (dob.year < effectiveMinYear || dob.isAfter(now)) {
      return l10n.validationDobInvalidRange;
    }
    final cutoff13 = DateTime(now.year - 13, now.month, now.day);
    final dobDay = DateTime(dob.year, dob.month, dob.day);
    if (dobDay.isAfter(cutoff13)) {
      return l10n.validationDobTooYoung;
    }
    return null;
  }

  static String formatIsoDate(DateTime date) {
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }
}
