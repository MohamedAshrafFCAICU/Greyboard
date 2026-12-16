import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_calendar_event.dart';
import '../entities/course_calendar_inputs.dart';
import '../repositories/i_course_calendar_repository.dart';

class UpdateCourseCalendarEventUseCase {
  final ICourseCalendarRepository repository;

  const UpdateCourseCalendarEventUseCase(this.repository);

  Future<Either<Failure, CourseCalendarEvent>> call(
    UpdateCourseCalendarEventInput input,
  ) => repository.updateEvent(input);
}
