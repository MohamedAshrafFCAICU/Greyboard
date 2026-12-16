import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_detail.dart';

/// Optional route `extra` payload carrying pre-loaded metadata for `0ms` header
/// hydration when navigating from [ClassworkTabSliver] to [AssignmentSubmissionsScreen].
class AssignmentSubmissionsRouteArgs {
  final CourseDetail course;
  final CourseAssignment assignment;

  const AssignmentSubmissionsRouteArgs({
    required this.course,
    required this.assignment,
  });
}
