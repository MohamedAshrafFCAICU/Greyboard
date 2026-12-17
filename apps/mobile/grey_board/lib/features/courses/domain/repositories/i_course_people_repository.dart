import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../entities/course_people_inputs.dart';

/// Domain repository contract for Course People (accepted roster, waitlist
/// requests, role promotion, and member removal).
abstract class ICoursePeopleRepository {
  /// Synchronous 0ms cache seed from encrypted `course_people_box`.
  CoursePeopleCacheSnapshot? getCachedPeopleSync(String courseId);

  Stream<CoursePeopleSnapshot> get peopleUpdates;

  Stream<String> get courseRemovedEvents;

  Future<Either<Failure, CoursePeopleSnapshot>> getCoursePeople(
    String courseId, {
    bool allowWaitlist = false,
    bool forceRefresh = false,
  });

  Future<Either<Failure, CoursePeopleSnapshot>> respondToEnrollment(
    RespondToEnrollmentInput input,
  );

  Future<
    Either<
      Failure,
      ({CoursePeopleSnapshot snapshot, BulkEnrollmentRespondResult result})
    >
  >
  respondToEnrollmentsBulk(RespondToEnrollmentsBulkInput input);

  Future<Either<Failure, CoursePeopleSnapshot>> manageEnrollment(
    ManageEnrollmentInput input,
  );

  Future<Either<Failure, CoursePeopleSnapshot>> resetStudentDevice({
    required String courseId,
    required String studentUserId,
  });

  void resetHydration();
}
