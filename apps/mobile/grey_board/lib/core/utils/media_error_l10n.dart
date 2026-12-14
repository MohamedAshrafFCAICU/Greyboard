import '../errors/failures.dart';
import '../l10n/generated/app_localizations.dart';
import 'media_file_validator.dart';

/// Shared localization mappers for [MediaInputErrorCode] and
/// [MediaValidationErrorCode] so feature UIs never duplicate switch blocks.
extension MediaErrorL10nX on AppLocalizations {
  String mediaInputErrorMessage(MediaInputErrorCode code) => switch (code) {
    MediaInputErrorCode.fileTooLarge => mediaErrorTooLarge,
    MediaInputErrorCode.disallowedExtension ||
    MediaInputErrorCode.suspiciousFileName ||
    MediaInputErrorCode.invalidSignature => mediaErrorInvalidFormat,
    MediaInputErrorCode.unreadable ||
    MediaInputErrorCode.emptyFile => mediaErrorUnreadable,
  };

  String mediaValidationErrorMessage(MediaValidationErrorCode code) =>
      switch (code) {
        MediaValidationErrorCode.fileTooLarge => mediaErrorTooLarge,
        MediaValidationErrorCode.disallowedExtension ||
        MediaValidationErrorCode.suspiciousFileName ||
        MediaValidationErrorCode.invalidSignature => mediaErrorInvalidFormat,
        MediaValidationErrorCode.unreadable ||
        MediaValidationErrorCode.emptyFile => mediaErrorUnreadable,
      };
}
