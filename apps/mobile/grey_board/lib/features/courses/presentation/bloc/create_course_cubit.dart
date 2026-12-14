import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/create_course_result.dart';
import '../../domain/usecases/create_course_usecase.dart';
import 'create_course_state.dart';

class CreateCourseCubit extends Cubit<CreateCourseState> {
  static const Set<String> step1FieldKeys = {
    'coursename',
    'coursecode',
    'description',
    'coverimage',
    'coverimageurl',
  };

  final CreateCourseUseCase createCourseUseCase;

  CreateCourseCubit({required this.createCourseUseCase})
    : super(const CreateCourseState());

  Future<void> submit(CreateCourseInput input) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(
        isSubmitting: true,
        errorMessage: const FieldUpdate<String?>(null),
        fieldErrors: const {},
        mediaErrorCode: const FieldUpdate<MediaInputErrorCode?>(null),
        createdResult: const FieldUpdate<CreateCourseResult?>(null),
      ),
    );

    final result = await createCourseUseCase(input);
    if (isClosed) return;

    result.fold(
      (failure) {
        final fieldErrors = failure is ValidationFailure
            ? (failure.fieldErrors ?? const <String, List<String>>{})
            : const <String, List<String>>{};
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: FieldUpdate<String?>(failure.message),
            fieldErrors: fieldErrors,
            mediaErrorCode: failure is MediaInputFailure
                ? FieldUpdate<MediaInputErrorCode?>(failure.code)
                : const FieldUpdate<MediaInputErrorCode?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (created) {
        emit(
          state.copyWith(
            isSubmitting: false,
            createdResult: FieldUpdate<CreateCourseResult?>(created),
            errorMessage: const FieldUpdate<String?>(null),
            fieldErrors: const {},
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  /// Returns `true` when any server validation error maps to a Step-1 field.
  static bool hasStep1FieldError(Map<String, List<String>> fieldErrors) {
    for (final key in fieldErrors.keys) {
      if (step1FieldKeys.contains(key.trim().toLowerCase())) {
        return true;
      }
    }
    return false;
  }
}
