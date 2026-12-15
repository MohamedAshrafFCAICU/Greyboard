import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../repositories/i_course_attendance_repository.dart';

class GetCourseAttendanceUseCase {
  final ICourseAttendanceRepository repository;

  const GetCourseAttendanceUseCase(this.repository);

  Future<Either<Failure, CourseAttendanceSnapshot>> call(
    String courseId, {
    required bool isStudentView,
    bool forceRefresh = false,
  }) => repository.getCourseAttendance(
    courseId,
    isStudentView: isStudentView,
    forceRefresh: forceRefresh,
  );
}
