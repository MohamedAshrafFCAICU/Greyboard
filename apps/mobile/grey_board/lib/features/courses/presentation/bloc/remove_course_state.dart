import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/delete_course_options.dart';

class RemoveCourseState extends Equatable {
  final DeleteCourseOptions options;
  final bool isSubmitting;
  final bool showSelectionRequiredError;
  final DeleteCourseResult? result;
  final bool accessRevoked;
  final String? errorMessage;
  final DateTime? actionTimestamp;

  const RemoveCourseState({
    this.options = const DeleteCourseOptions(),
    this.isSubmitting = false,
    this.showSelectionRequiredError = false,
    this.result,
    this.accessRevoked = false,
    this.errorMessage,
    this.actionTimestamp,
  });

  RemoveCourseState copyWith({
    DeleteCourseOptions? options,
    bool? isSubmitting,
    bool? showSelectionRequiredError,
    FieldUpdate<DeleteCourseResult?>? result,
    bool? accessRevoked,
    FieldUpdate<String?>? errorMessage,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return RemoveCourseState(
      options: options ?? this.options,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      showSelectionRequiredError:
          showSelectionRequiredError ?? this.showSelectionRequiredError,
      result: result != null ? result.value : this.result,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    options,
    isSubmitting,
    showSelectionRequiredError,
    result,
    accessRevoked,
    errorMessage,
    actionTimestamp,
  ];
}
