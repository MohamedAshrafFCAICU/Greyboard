import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_member.dart';
import '../repositories/i_course_people_repository.dart';

class ResetStudentDeviceUseCase {
  final ICoursePeopleRepository repository;

  const ResetStudentDeviceUseCase(this.repository);

  Future<Either<Failure, CoursePeopleSnapshot>> call({
    required String courseId,
    required String studentUserId,
  }) => repository.resetStudentDevice(
    courseId: courseId,
    studentUserId: studentUserId,
  );
}
