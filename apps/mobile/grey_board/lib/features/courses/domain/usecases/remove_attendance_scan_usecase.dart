import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class RemoveAttendanceScanUseCase {
  final ICourseAttendanceRepository repository;

  const RemoveAttendanceScanUseCase(this.repository);

  Future<Either<Failure, CourseAttendanceSnapshot>> call(
    RemoveAttendanceScanInput input,
  ) => repository.removeScan(input);
}
