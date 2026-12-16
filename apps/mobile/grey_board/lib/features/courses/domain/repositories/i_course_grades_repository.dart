import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_gradebook.dart';
import '../entities/course_grades_inputs.dart';

abstract class ICourseGradesRepository {
  CourseGradesCacheSnapshot? getCachedGradebookSync(
    String courseId, {
    bool? isStudentView,
  });

  Future<Either<Failure, CourseGradebookSnapshot>> getCourseGradebook(
    String courseId, {
    required bool isStudentView,
    bool forceRefresh = false,
  });

  Future<Either<Failure, CourseGradebookSnapshot>> assignStudentGrade(
    AssignStudentGradeInput input,
  );

  Future<Either<Failure, CourseGradebookSnapshot>> updateTotalPoints(
    UpdateGradeItemTotalPointsInput input,
  );

  Future<Either<Failure, CourseGradebookSnapshot>> reorderGradeItems(
    ReorderGradeItemsInput input,
  );

  Future<Either<Failure, CourseGradebookSnapshot>> importExternalGrades(
    ImportExternalGradesInput input,
  );

  Future<Either<Failure, Uint8List>> downloadGradebook(String courseId);

  void resetHydration();

  Stream<CourseGradebookSnapshot> get gradesUpdates;

  Stream<String> get courseRemovedEvents;
}
