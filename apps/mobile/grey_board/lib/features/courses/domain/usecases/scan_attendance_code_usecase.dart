import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class ScanAttendanceCodeUseCase {
  final ICourseAttendanceRepository repository;

  const ScanAttendanceCodeUseCase(this.repository);

  Future<Either<Failure, Unit>> call(ScanAttendanceCodeInput input) =>
      repository.scanCode(input);
}
