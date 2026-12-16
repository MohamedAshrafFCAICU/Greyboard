import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_calendar_event.dart';
import '../repositories/i_course_calendar_repository.dart';

class GetCourseCalendarEventsUseCase {
  final ICourseCalendarRepository repository;

  const GetCourseCalendarEventsUseCase(this.repository);

  Future<Either<Failure, List<CourseCalendarEvent>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getCourseEvents(courseId, forceRefresh: forceRefresh);
}
