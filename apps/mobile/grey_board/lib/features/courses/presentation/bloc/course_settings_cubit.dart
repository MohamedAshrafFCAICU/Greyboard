import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/update_course_input.dart';
import '../../domain/usecases/update_course_usecase.dart';
import 'course_settings_state.dart';

class CourseSettingsCubit extends Cubit<CourseSettingsState> {
  static const Set<String> step1FieldKeys = {
    'coursename',
    'coursecode',
    'description',
    'coverimage',
    'coverimageurl',
  };

  final UpdateCourseUseCase updateCourseUseCase;

  CourseSettingsCubit({required this.updateCourseUseCase})
    : super(const CourseSettingsState());

  Future<void> submit(UpdateCourseInput input) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(
        isSubmitting: true,
        errorMessage: const FieldUpdate<String?>(null),
        fieldErrors: const {},
        mediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
        updatedCourse: const FieldUpdate<CourseDetail?>(null),
      ),
    );

    final result = await updateCourseUseCase(input);
    if (isClosed) return;

    result.fold(
      (failure) {
        final fieldErrors = failure is ValidationFailure
            ? (failure.fieldErrors ?? const <String, List<String>>{})
            : const <String, List<String>>{};
        emit(
          state.copyWith(
            isSubmitting: false,
            accessRevoked: failure is CourseAccessRevokedFailure,
            errorMessage: FieldUpdate<String?>(failure.message),
            fieldErrors: fieldErrors,
            mediaErrorCode: failure is MediaInputFailure
                ? FieldUpdate<MediaInputErrorCode?>(failure.code)
                : const FieldUpdate<MediaInputErrorCode?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (updated) {
        emit(
          state.copyWith(
            isSubmitting: false,
            updatedCourse: FieldUpdate<CourseDetail?>(updated),
            errorMessage: const FieldUpdate<String?>(null),
            fieldErrors: const {},
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  static bool hasStep1FieldError(Map<String, List<String>> fieldErrors) {
    for (final key in fieldErrors.keys) {
      if (step1FieldKeys.contains(key.trim().toLowerCase())) {
        return true;
      }
    }
    return false;
  }
}
