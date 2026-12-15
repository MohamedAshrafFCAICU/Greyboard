import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class AddStudentAttendanceUseCase {
  final ICourseAttendanceRepository repository;

  const AddStudentAttendanceUseCase(this.repository);

  Future<Either<Failure, CourseAttendanceSnapshot>> call(
    AddStudentAttendanceInput input,
  ) => repository.addStudentManually(input);
}
