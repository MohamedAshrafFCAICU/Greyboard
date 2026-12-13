import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/domain/password_policy_status.dart';
import '../../../../core/l10n/generated/app_localizations.dart';

export '../../../../core/constants/country_dial_constants.dart'
    show PhoneDialCodeOption, SplitPhoneNumber;

/// Auth-specific validation helpers plus re-exported canonical country &
/// dial-code constants from [CountryDialConstants].
class AuthConstants {
  const AuthConstants._();

  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9_]{3,50}$');

  static List<PhoneDialCodeOption> get phoneDialCodes =>
      CountryDialConstants.phoneDialCodes;

  static List<String> get validCountries => CountryDialConstants.validCountries;

  static String? validateName(
    String? value, {
    required bool isFirstName,
    required AppLocalizations l10n,
  }) => CountryDialConstants.validateName(
    value,
    isFirstName: isFirstName,
    l10n: l10n,
  );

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
  }) => CountryDialConstants.validateEmail(value, l10n: l10n);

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
  }) => CountryDialConstants.validateOptionalPhone(value, l10n: l10n);

  static String? buildNormalizedFullPhone({
    required String dialCode,
    required String rawLocalPhone,
  }) => CountryDialConstants.buildNormalizedFullPhone(
    dialCode: dialCode,
    rawLocalPhone: rawLocalPhone,
  );

  static String? validateDateOfBirth(
    DateTime? dob, {
    required AppLocalizations l10n,
  }) => CountryDialConstants.validateDateOfBirth(dob, l10n: l10n);

  static String formatIsoDate(DateTime date) =>
      CountryDialConstants.formatIsoDate(date);
}
