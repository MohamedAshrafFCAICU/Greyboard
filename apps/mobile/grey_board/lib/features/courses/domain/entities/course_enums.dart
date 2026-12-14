/// Role held by the authenticated user within an enrolled or created course.
enum CourseUserRole {
  creator,
  instructor,
  student;

  static CourseUserRole? fromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;
    return switch (normalized) {
      'creator' => CourseUserRole.creator,
      'instructor' => CourseUserRole.instructor,
      'student' => CourseUserRole.student,
      _ => null,
    };
  }
}

/// Course discoverability setting (`CourseVisibility` on backend).
enum CourseVisibility {
  public(0),
  private(1);

  final int wireValue;
  const CourseVisibility(this.wireValue);

  static CourseVisibility fromWire(dynamic raw) {
    if (raw is int) {
      return raw == 0 ? CourseVisibility.public : CourseVisibility.private;
    }
    final normalized = raw?.toString().trim().toLowerCase();
    if (normalized == '0' || normalized == 'public') {
      return CourseVisibility.public;
    }
    return CourseVisibility.private;
  }
}

/// Student ID assignment strategy (`StudentIdGenerationType` on backend).
enum StudentIdGenerationType {
  manual(0),
  auto(1);

  final int wireValue;
  const StudentIdGenerationType(this.wireValue);

  static StudentIdGenerationType? fromWire(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) {
      return raw == 0
          ? StudentIdGenerationType.manual
          : StudentIdGenerationType.auto;
    }
    final normalized = raw.toString().trim().toLowerCase();
    if (normalized == '0' || normalized == 'manual') {
      return StudentIdGenerationType.manual;
    }
    if (normalized == '1' || normalized == 'auto') {
      return StudentIdGenerationType.auto;
    }
    return null;
  }
}

/// Outcome returned by `POST /api/course/join`.
enum JoinCourseStatus {
  enrolled,
  waitlisted;

  static JoinCourseStatus fromWire(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    if (normalized.contains('waitlist')) {
      return JoinCourseStatus.waitlisted;
    }
    return JoinCourseStatus.enrolled;
  }
}
