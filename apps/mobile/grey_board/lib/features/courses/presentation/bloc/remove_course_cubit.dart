import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/delete_course_options.dart';
import '../../domain/usecases/delete_course_usecase.dart';
import 'remove_course_state.dart';

class RemoveCourseCubit extends Cubit<RemoveCourseState> {
  final DeleteCourseUseCase deleteCourseUseCase;

  RemoveCourseCubit({required this.deleteCourseUseCase})
    : super(const RemoveCourseState());

  void updateOptions(DeleteCourseOptions options) {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(
        options: options,
        showSelectionRequiredError: false,
        errorMessage: const FieldUpdate<String?>(null),
      ),
    );
  }

  void toggleAllDataSections() {
    if (state.isSubmitting) return;
    final selectAll = !state.options.areAllDataSectionsSelected;
    updateOptions(state.options.withAllDataSections(selectAll));
  }

  Future<void> submit(String courseId) async {
    if (state.isSubmitting) return;
    if (!state.options.hasAnySelection) {
      emit(state.copyWith(showSelectionRequiredError: true));
      return;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        showSelectionRequiredError: false,
        errorMessage: const FieldUpdate<String?>(null),
        result: const FieldUpdate<DeleteCourseResult?>(null),
      ),
    );

    final response = await deleteCourseUseCase(courseId, state.options);
    if (isClosed) return;

    response.fold(
      (failure) {
        emit(
          state.copyWith(
            isSubmitting: false,
            accessRevoked: failure is CourseAccessRevokedFailure,
            errorMessage: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (deleteResult) {
        emit(
          state.copyWith(
            isSubmitting: false,
            result: FieldUpdate<DeleteCourseResult?>(deleteResult),
            errorMessage: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }
}
