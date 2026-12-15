import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class PublishAttendanceGradesUseCase {
  final ICourseAttendanceRepository repository;

  const PublishAttendanceGradesUseCase(this.repository);

  Future<Either<Failure, Unit>> call(PublishAttendanceGradesInput input) =>
      repository.publishGrades(input);
}
