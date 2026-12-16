import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_calendar_event.dart';
import '../entities/course_calendar_inputs.dart';
import '../repositories/i_course_calendar_repository.dart';

class CreateCourseCalendarEventUseCase {
  final ICourseCalendarRepository repository;

  const CreateCourseCalendarEventUseCase(this.repository);

  Future<Either<Failure, List<CourseCalendarEvent>>> call(
    CreateCourseCalendarEventInput input,
  ) => repository.createEvent(input);
}
