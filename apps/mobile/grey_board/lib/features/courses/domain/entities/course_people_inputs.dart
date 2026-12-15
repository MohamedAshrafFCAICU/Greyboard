import 'package:equatable/equatable.dart';

import 'course_enums.dart';
import 'course_member.dart';

/// Wire enum matching `.NET` `EnrollmentResponse` (`Reject = 0`, `Accept = 1`).
enum EnrollmentResponseChoice {
  reject(0),
  accept(1);

  final int wireValue;
  const EnrollmentResponseChoice(this.wireValue);
}

/// Wire enum matching `.NET` `EnrollmentAction` (`Remove = 0`, `AssignInstructor = 1`).
enum CoursePeopleAction {
  remove(0),
  assignInstructor(1);

  final int wireValue;
  const CoursePeopleAction(this.wireValue);
}

/// Input for `POST /api/course/{id}/enrollments/respond`.
class RespondToEnrollmentInput extends Equatable {
  final String courseId;
  final String userId;
  final EnrollmentResponseChoice response;
  final StudentIdGenerationType? idGenType;
  final WaitingListRequest? pendingRequest;

  const RespondToEnrollmentInput({
    required this.courseId,
    required this.userId,
    required this.response,
    this.idGenType,
    this.pendingRequest,
  });

  @override
  List<Object?> get props => [
    courseId,
    userId,
    response,
    idGenType,
    pendingRequest,
  ];
}

/// Input for `POST /api/course/{id}/enrollments/respond-bulk`.
class RespondToEnrollmentsBulkInput extends Equatable {
  final String courseId;
  final List<String> userIds;
  final EnrollmentResponseChoice response;

  const RespondToEnrollmentsBulkInput({
    required this.courseId,
    required this.userIds,
    required this.response,
  });

  @override
  List<Object?> get props => [courseId, userIds, response];
}

/// Input for `POST /api/course/{id}/enrollments/manage`.
class ManageEnrollmentInput extends Equatable {
  final String courseId;
  final String userId;
  final CoursePeopleAction action;

  const ManageEnrollmentInput({
    required this.courseId,
    required this.userId,
    required this.action,
  });

  @override
  List<Object?> get props => [courseId, userId, action];
}
