import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class DeleteAttendanceTopicUseCase {
  final ICourseAttendanceRepository repository;

  const DeleteAttendanceTopicUseCase(this.repository);

  Future<Either<Failure, CourseAttendanceSnapshot>> call(
    DeleteAttendanceTopicInput input,
  ) => repository.deleteTopic(input);
}
