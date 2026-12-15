import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';

class CourseSettingsState extends Equatable {
  final bool isSubmitting;
  final CourseDetail? updatedCourse;
  final bool accessRevoked;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;
  final MediaInputErrorCode? mediaErrorCode;
  final DateTime? actionTimestamp;

  const CourseSettingsState({
    this.isSubmitting = false,
    this.updatedCourse,
    this.accessRevoked = false,
    this.errorMessage,
    this.fieldErrors = const {},
    this.mediaErrorCode,
    this.actionTimestamp,
  });

  String? firstFieldError(String field) {
    final target = field.trim().toLowerCase();
    for (final entry in fieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  CourseSettingsState copyWith({
    bool? isSubmitting,
    FieldUpdate<CourseDetail?>? updatedCourse,
    bool? accessRevoked,
    FieldUpdate<String?>? errorMessage,
    Map<String, List<String>>? fieldErrors,
    FieldUpdate<MediaInputErrorCode?>? mediaErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CourseSettingsState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      updatedCourse: updatedCourse != null
          ? updatedCourse.value
          : this.updatedCourse,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      mediaErrorCode: mediaErrorCode != null
          ? mediaErrorCode.value
          : this.mediaErrorCode,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    isSubmitting,
    updatedCourse,
    accessRevoked,
    errorMessage,
    fieldErrors,
    mediaErrorCode,
    actionTimestamp,
  ];
}
