import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Input for assigning or updating an individual student's grade in a column.
class AssignStudentGradeInput extends Equatable {
  final String courseId;
  final String gradeItemId;
  final String studentUserId;
  final double score;

  const AssignStudentGradeInput({
    required this.courseId,
    required this.gradeItemId,
    required this.studentUserId,
    required this.score,
  });

  @override
  List<Object?> get props => [courseId, gradeItemId, studentUserId, score];
}

/// Input for updating a grade item's total points (backend scales existing scores).
class UpdateGradeItemTotalPointsInput extends Equatable {
  final String courseId;
  final String gradeItemId;
  final double totalPoints;

  const UpdateGradeItemTotalPointsInput({
    required this.courseId,
    required this.gradeItemId,
    required this.totalPoints,
  });

  @override
  List<Object?> get props => [courseId, gradeItemId, totalPoints];
}

/// Single item order entry for [ReorderGradeItemsInput].
class GradeItemOrderInput extends Equatable {
  final String gradeItemId;
  final int orderIndex;

  const GradeItemOrderInput({
    required this.gradeItemId,
    required this.orderIndex,
  });

  @override
  List<Object?> get props => [gradeItemId, orderIndex];
}

/// Input for reordering gradebook columns.
class ReorderGradeItemsInput extends Equatable {
  final String courseId;
  final List<GradeItemOrderInput> items;

  const ReorderGradeItemsInput({required this.courseId, required this.items});

  @override
  List<Object?> get props => [courseId, items];
}

/// Input for importing external `.xlsx` grade columns.
class ImportExternalGradesInput extends Equatable {
  final String courseId;
  final String filePath;
  final String fileName;
  final Uint8List? bytes;

  const ImportExternalGradesInput({
    required this.courseId,
    required this.filePath,
    required this.fileName,
    this.bytes,
  });

  @override
  List<Object?> get props => [courseId, filePath, fileName, bytes];
}
