import 'package:equatable/equatable.dart';

/// Accepted roster role returned by `GET /api/course/{id}/enrollments`
/// (backend excludes the course Creator from this endpoint).
enum CourseMemberRole {
  instructor,
  student;

  static CourseMemberRole fromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return normalized == 'instructor'
        ? CourseMemberRole.instructor
        : CourseMemberRole.student;
  }
}

/// Pure-Dart domain entity for an accepted course member (`Instructor` or `Student`).
class CourseMember extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? profilePicUrl;
  final String? studentIdInCourse;
  final CourseMemberRole role;
  final DateTime? enrollmentRequestedAt;
  final String? boundDeviceName;
  final String? boundDevicePlatform;
  final DateTime? deviceBoundAt;
  final bool hasBoundDevice;

  const CourseMember({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.profilePicUrl,
    this.studentIdInCourse,
    required this.role,
    this.enrollmentRequestedAt,
    this.boundDeviceName,
    this.boundDevicePlatform,
    this.deviceBoundAt,
    this.hasBoundDevice = false,
  });

  String get fullName {
    final combined = '${firstName.trim()} ${lastName.trim()}'.trim();
    return combined.isNotEmpty ? combined : email;
  }

  CourseMember copyWith({
    String? userId,
    String? firstName,
    String? lastName,
    String? email,
    String? profilePicUrl,
    String? studentIdInCourse,
    CourseMemberRole? role,
    DateTime? enrollmentRequestedAt,
    String? boundDeviceName,
    String? boundDevicePlatform,
    DateTime? deviceBoundAt,
    bool? hasBoundDevice,
  }) {
    return CourseMember(
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      profilePicUrl: profilePicUrl ?? this.profilePicUrl,
      studentIdInCourse: studentIdInCourse ?? this.studentIdInCourse,
      role: role ?? this.role,
      enrollmentRequestedAt:
          enrollmentRequestedAt ?? this.enrollmentRequestedAt,
      boundDeviceName: boundDeviceName ?? this.boundDeviceName,
      boundDevicePlatform: boundDevicePlatform ?? this.boundDevicePlatform,
      deviceBoundAt: deviceBoundAt ?? this.deviceBoundAt,
      hasBoundDevice: hasBoundDevice ?? this.hasBoundDevice,
    );
  }

  CourseMember clearedBoundDevice() => CourseMember(
    userId: userId,
    firstName: firstName,
    lastName: lastName,
    email: email,
    profilePicUrl: profilePicUrl,
    studentIdInCourse: studentIdInCourse,
    role: role,
    enrollmentRequestedAt: enrollmentRequestedAt,
    boundDeviceName: null,
    boundDevicePlatform: null,
    deviceBoundAt: null,
    hasBoundDevice: false,
  );

  @override
  List<Object?> get props => [
    userId,
    firstName,
    lastName,
    email,
    profilePicUrl,
    studentIdInCourse,
    role,
    enrollmentRequestedAt,
    boundDeviceName,
    boundDevicePlatform,
    deviceBoundAt,
    hasBoundDevice,
  ];
}

/// Pure-Dart domain entity for a pending waitlist join request.
class WaitingListRequest extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? profilePicUrl;
  final String? studentIdInCourse;
  final DateTime requestedAt;

  const WaitingListRequest({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.profilePicUrl,
    this.studentIdInCourse,
    required this.requestedAt,
  });

  String get fullName {
    final combined = '${firstName.trim()} ${lastName.trim()}'.trim();
    return combined.isNotEmpty ? combined : email;
  }

  CourseMember toAcceptedStudent() {
    return CourseMember(
      userId: userId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      profilePicUrl: profilePicUrl,
      studentIdInCourse: studentIdInCourse,
      role: CourseMemberRole.student,
      enrollmentRequestedAt: requestedAt,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    firstName,
    lastName,
    email,
    profilePicUrl,
    studentIdInCourse,
    requestedAt,
  ];
}

/// Aggregate snapshot of a course's roster and pending waitlist requests.
class CoursePeopleSnapshot extends Equatable {
  final String courseId;
  final int numberOfStudents;
  final List<CourseMember> instructors;
  final List<CourseMember> students;
  final List<WaitingListRequest> pendingRequests;

  const CoursePeopleSnapshot({
    required this.courseId,
    required this.numberOfStudents,
    this.instructors = const <CourseMember>[],
    this.students = const <CourseMember>[],
    this.pendingRequests = const <WaitingListRequest>[],
  });

  bool get isEmpty =>
      instructors.isEmpty && students.isEmpty && pendingRequests.isEmpty;

  CoursePeopleSnapshot copyWith({
    String? courseId,
    int? numberOfStudents,
    List<CourseMember>? instructors,
    List<CourseMember>? students,
    List<WaitingListRequest>? pendingRequests,
  }) {
    return CoursePeopleSnapshot(
      courseId: courseId ?? this.courseId,
      numberOfStudents: numberOfStudents ?? this.numberOfStudents,
      instructors: instructors ?? this.instructors,
      students: students ?? this.students,
      pendingRequests: pendingRequests ?? this.pendingRequests,
    );
  }

  @override
  List<Object?> get props => [
    courseId,
    numberOfStudents,
    instructors,
    students,
    pendingRequests,
  ];
}

/// Synchronous 0ms cache seed returned by `ICoursePeopleRepository.getCachedPeopleSync`.
class CoursePeopleCacheSnapshot extends Equatable {
  final CoursePeopleSnapshot snapshot;
  final bool isHydrated;

  const CoursePeopleCacheSnapshot({
    required this.snapshot,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [snapshot, isHydrated];
}

/// Result returned by `POST /api/course/{id}/enrollments/respond-bulk`.
class BulkEnrollmentRespondResult extends Equatable {
  final int totalProcessed;
  final int acceptedCount;
  final int rejectedCount;
  final int rejectedDueToCapacityCount;

  const BulkEnrollmentRespondResult({
    required this.totalProcessed,
    required this.acceptedCount,
    required this.rejectedCount,
    required this.rejectedDueToCapacityCount,
  });

  @override
  List<Object?> get props => [
    totalProcessed,
    acceptedCount,
    rejectedCount,
    rejectedDueToCapacityCount,
  ];
}
