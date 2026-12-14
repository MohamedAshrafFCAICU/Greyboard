import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/create_course_result.dart';

class CreateCourseState extends Equatable {
  final bool isSubmitting;
  final CreateCourseResult? createdResult;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;
  final MediaInputErrorCode? mediaErrorCode;
  final DateTime? actionTimestamp;

  const CreateCourseState({
    this.isSubmitting = false,
    this.createdResult,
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

  CreateCourseState copyWith({
    bool? isSubmitting,
    FieldUpdate<CreateCourseResult?>? createdResult,
    FieldUpdate<String?>? errorMessage,
    Map<String, List<String>>? fieldErrors,
    FieldUpdate<MediaInputErrorCode?>? mediaErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CreateCourseState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      createdResult: createdResult != null
          ? createdResult.value
          : this.createdResult,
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
    createdResult,
    errorMessage,
    fieldErrors,
    mediaErrorCode,
    actionTimestamp,
  ];
}
