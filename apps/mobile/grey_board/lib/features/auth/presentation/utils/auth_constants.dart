import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../domain/entities/password_policy_status.dart';

class PhoneDialCodeOption {
  final String dialCode;
  final String isoCode;

  const PhoneDialCodeOption(this.dialCode, this.isoCode);

  String get displayLabel => '\u2066$dialCode\u2069 $isoCode';
}

/// Canonical country, dial-code, and form-validation helpers aligned with
/// `FCAI.Greyboard.API` (`CountryList.cs`, `RegisterUserRequestValidator.cs`,
/// `CompleteProfileRequestValidator.cs`, and `apps/web`).
class AuthConstants {
  const AuthConstants._();

  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9_]{3,50}$');
  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _localPhoneDigitsPattern = RegExp(r'^\d{6,14}$');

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

  static String? validateUsername(
    String? value, {
    required AppLocalizations l10n,
    bool enforceFormat = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return l10n.validationUsernameRequired;
    if (enforceFormat && !_usernamePattern.hasMatch(trimmed)) {
      return l10n.validationUsernameRules;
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

  static String? validatePassword(
    String? value, {
    required AppLocalizations l10n,
    bool enforcePolicy = true,
  }) {
    final raw = value ?? '';
    if (raw.isEmpty) return l10n.validationPasswordRequired;
    if (enforcePolicy && !PasswordPolicyStatus.evaluate(raw).isValid) {
      return l10n.validationPasswordPolicy;
    }
    return null;
  }

  static String? validateConfirmPassword(
    String? value, {
    required String password,
    required AppLocalizations l10n,
  }) {
    final raw = value ?? '';
    if (raw.isEmpty) return l10n.validationConfirmPasswordRequired;
    if (raw != password) return l10n.validationPasswordsMismatch;
    return null;
  }

  static String? validateOptionalPhone(
    String? value, {
    required AppLocalizations l10n,
  }) {
    final normalized = ArabicNumberUtils.normalizeDigits(value ?? '').trim();
    if (normalized.isEmpty) return null;
    final digitsOnly = normalized.replaceAll(RegExp(r'[\s\-()]'), '');
    if (!_localPhoneDigitsPattern.hasMatch(digitsOnly)) {
      return l10n.validationPhoneInvalid;
    }
    return null;
  }

  static String? buildNormalizedFullPhone({
    required String dialCode,
    required String rawLocalPhone,
  }) {
    final normalized = ArabicNumberUtils.normalizeDigits(rawLocalPhone)
        .trim()
        .replaceAll(RegExp(r'[\s\-()]'), '');
    if (normalized.isEmpty) return null;
    final cleanLocal = normalized.startsWith('0')
        ? normalized.substring(1)
        : normalized;
    return '$dialCode$cleanLocal';
  }

  static String? validateDateOfBirth(
    DateTime? dob, {
    required AppLocalizations l10n,
  }) {
    if (dob == null) return l10n.validationDobRequired;
    final now = DateTime.now().toUtc();
    if (dob.year < 1900 || dob.isAfter(now)) {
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
