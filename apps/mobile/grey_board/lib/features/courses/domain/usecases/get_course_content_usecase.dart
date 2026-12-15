import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/material_module.dart';
import '../repositories/i_course_content_repository.dart';

class GetCourseContentUseCase {
  final ICourseContentRepository repository;

  const GetCourseContentUseCase(this.repository);

  Future<Either<Failure, List<MaterialModule>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getModulesWithContent(courseId, forceRefresh: forceRefresh);
}
