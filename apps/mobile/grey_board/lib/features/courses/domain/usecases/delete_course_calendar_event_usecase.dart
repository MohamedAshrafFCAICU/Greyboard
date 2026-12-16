import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_calendar_inputs.dart';
import '../repositories/i_course_calendar_repository.dart';

class DeleteCourseCalendarEventUseCase {
  final ICourseCalendarRepository repository;

  const DeleteCourseCalendarEventUseCase(this.repository);

  Future<Either<Failure, Unit>> call(DeleteCourseCalendarEventInput input) =>
      repository.deleteEvent(input);
}
