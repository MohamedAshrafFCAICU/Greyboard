import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_course_grades_repository.dart';

class DownloadGradebookUseCase {
  final ICourseGradesRepository repository;

  const DownloadGradebookUseCase(this.repository);

  Future<Either<Failure, Uint8List>> call(String courseId) =>
      repository.downloadGradebook(courseId);
}
