import '../errors/failures.dart';
import '../l10n/generated/app_localizations.dart';
import '../network/course_forbidden_classifier.dart';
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

  /// Localized error message tailored for general course attachments (never
  /// claiming photo-only limits or image formats).
  String attachmentInputErrorMessage(MediaInputErrorCode code) =>
      switch (code) {
        MediaInputErrorCode.fileTooLarge => attachmentErrorTooLarge,
        MediaInputErrorCode.disallowedExtension ||
        MediaInputErrorCode.suspiciousFileName ||
        MediaInputErrorCode.invalidSignature => attachmentErrorInvalidFormat,
        MediaInputErrorCode.unreadable ||
        MediaInputErrorCode.emptyFile => attachmentErrorUnreadable,
      };

  /// Localized validation message tailored for general course attachments.
  String attachmentValidationErrorMessage(MediaValidationErrorCode code) =>
      switch (code) {
        MediaValidationErrorCode.fileTooLarge => attachmentErrorTooLarge,
        MediaValidationErrorCode.disallowedExtension ||
        MediaValidationErrorCode.suspiciousFileName ||
        MediaValidationErrorCode.invalidSignature =>
          attachmentErrorInvalidFormat,
        MediaValidationErrorCode.unreadable ||
        MediaValidationErrorCode.emptyFile => attachmentErrorUnreadable,
      };

  /// Localized message for non-revocation device-lock or material-restriction
  /// error codes emitted by [CourseForbiddenClassifier].
  String? courseRestrictionErrorMessage(String? errorCode) =>
      switch (errorCode) {
        CourseForbiddenClassifier.deviceLockedCode => deviceLockedError,
        CourseForbiddenClassifier.deviceIdRequiredCode => deviceIdRequiredError,
        CourseForbiddenClassifier.downloadDisabledCode => downloadDisabledError,
        CourseForbiddenClassifier.protectedClientRequiredCode =>
          protectedClientRequiredError,
        _ => null,
      };
}
