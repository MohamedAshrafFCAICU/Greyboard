import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_calendar_event.dart';
import '../entities/course_calendar_inputs.dart';

/// Repository contract for Course Calendar (Tier 2 SWR + Tier 3 Security Lock).
abstract class ICourseCalendarRepository {
  CourseCalendarCacheSnapshot? getCachedCalendarSync(String courseId);

  Stream<({String courseId, List<CourseCalendarEvent> events})>
  get calendarUpdates;

  Stream<String> get courseRemovedEvents;

  Future<Either<Failure, List<CourseCalendarEvent>>> getCourseEvents(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, List<CourseCalendarEvent>>> createEvent(
    CreateCourseCalendarEventInput input,
  );

  Future<Either<Failure, CourseCalendarEvent>> updateEvent(
    UpdateCourseCalendarEventInput input,
  );

  Future<Either<Failure, Unit>> deleteEvent(
    DeleteCourseCalendarEventInput input,
  );

  void resetHydration();
}
