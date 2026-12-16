import 'package:equatable/equatable.dart';

/// Backend-aligned grade item source category (`GradeItemType` enum).
enum GradeItemType { assignment, quiz, attendance, external }

/// Single published gradebook column belonging to a course.
class GradeItem extends Equatable {
  final String gradeItemId;
  final String name;
  final double totalPoints;
  final int orderIndex;
  final GradeItemType type;
  final String? assignmentId;
  final String? quizId;
  final String? attendanceId;

  const GradeItem({
    required this.gradeItemId,
    required this.name,
    required this.totalPoints,
    required this.orderIndex,
    required this.type,
    this.assignmentId,
    this.quizId,
    this.attendanceId,
  });

  String? get linkedEntityId => assignmentId ?? quizId ?? attendanceId;

  GradeItem copyWith({
    String? gradeItemId,
    String? name,
    double? totalPoints,
    int? orderIndex,
    GradeItemType? type,
    String? assignmentId,
    String? quizId,
    String? attendanceId,
  }) {
    return GradeItem(
      gradeItemId: gradeItemId ?? this.gradeItemId,
      name: name ?? this.name,
      totalPoints: totalPoints ?? this.totalPoints,
      orderIndex: orderIndex ?? this.orderIndex,
      type: type ?? this.type,
      assignmentId: assignmentId ?? this.assignmentId,
      quizId: quizId ?? this.quizId,
      attendanceId: attendanceId ?? this.attendanceId,
    );
  }

  @override
  List<Object?> get props => [
    gradeItemId,
    name,
    totalPoints,
    orderIndex,
    type,
    assignmentId,
    quizId,
    attendanceId,
  ];
}

/// Student row inside the course gradebook with per-item scores and totals.
class StudentGradeRow extends Equatable {
  final String studentUserId;
  final String? studentIdInCourse;
  final String fullName;
  final Map<String, double> grades;
  final double totalScore;
  final double totalPercentage;

  const StudentGradeRow({
    required this.studentUserId,
    this.studentIdInCourse,
    required this.fullName,
    this.grades = const <String, double>{},
    required this.totalScore,
    required this.totalPercentage,
  });

  double? scoreFor(String gradeItemId) => grades[gradeItemId];

  StudentGradeRow copyWith({
    String? studentUserId,
    String? studentIdInCourse,
    String? fullName,
    Map<String, double>? grades,
    double? totalScore,
    double? totalPercentage,
  }) {
    return StudentGradeRow(
      studentUserId: studentUserId ?? this.studentUserId,
      studentIdInCourse: studentIdInCourse ?? this.studentIdInCourse,
      fullName: fullName ?? this.fullName,
      grades: grades ?? this.grades,
      totalScore: totalScore ?? this.totalScore,
      totalPercentage: totalPercentage ?? this.totalPercentage,
    );
  }

  @override
  List<Object?> get props => [
    studentUserId,
    studentIdInCourse,
    fullName,
    grades,
    totalScore,
    totalPercentage,
  ];
}

/// Pure-Dart aggregate summary metrics computed for a [GradeItem] or student.
class GradesSummaryStats extends Equatable {
  final int gradedCount;
  final int totalCount;
  final double averageScore;
  final double averagePercentage;

  const GradesSummaryStats({
    required this.gradedCount,
    required this.totalCount,
    required this.averageScore,
    required this.averagePercentage,
  });

  factory GradesSummaryStats.forItem(
    GradeItem item,
    List<StudentGradeRow> students,
  ) {
    if (students.isEmpty) {
      return const GradesSummaryStats(
        gradedCount: 0,
        totalCount: 0,
        averageScore: 0.0,
        averagePercentage: 0.0,
      );
    }
    var graded = 0;
    var sum = 0.0;
    for (final student in students) {
      final score = student.scoreFor(item.gradeItemId);
      if (score != null) {
        graded++;
        sum += score;
      }
    }
    final avg = graded > 0 ? sum / graded : 0.0;
    final pct = item.totalPoints > 0 && graded > 0
        ? (avg / item.totalPoints) * 100.0
        : 0.0;
    return GradesSummaryStats(
      gradedCount: graded,
      totalCount: students.length,
      averageScore: (avg * 100).roundToDouble() / 100,
      averagePercentage: (pct * 100).roundToDouble() / 100,
    );
  }

  @override
  List<Object?> get props => [
    gradedCount,
    totalCount,
    averageScore,
    averagePercentage,
  ];
}

/// Role-validated Gradebook snapshot cached per course.
class CourseGradebookSnapshot extends Equatable {
  final String courseId;
  final bool isStudentView;
  final List<GradeItem> gradeItems;
  final List<StudentGradeRow> students;
  final double totalMaxPoints;

  const CourseGradebookSnapshot({
    required this.courseId,
    required this.isStudentView,
    this.gradeItems = const <GradeItem>[],
    this.students = const <StudentGradeRow>[],
    this.totalMaxPoints = 0.0,
  });

  int get badgeCount => gradeItems.length;

  StudentGradeRow? get studentRow =>
      students.isNotEmpty ? students.first : null;

  CourseGradebookSnapshot copyWith({
    String? courseId,
    bool? isStudentView,
    List<GradeItem>? gradeItems,
    List<StudentGradeRow>? students,
    double? totalMaxPoints,
  }) {
    return CourseGradebookSnapshot(
      courseId: courseId ?? this.courseId,
      isStudentView: isStudentView ?? this.isStudentView,
      gradeItems: gradeItems ?? this.gradeItems,
      students: students ?? this.students,
      totalMaxPoints: totalMaxPoints ?? this.totalMaxPoints,
    );
  }

  @override
  List<Object?> get props => [
    courseId,
    isStudentView,
    gradeItems,
    students,
    totalMaxPoints,
  ];
}

/// Synchronous 0ms cache seed returned by [ICourseGradesRepository].
class CourseGradesCacheSnapshot extends Equatable {
  final CourseGradebookSnapshot snapshot;
  final bool isHydrated;

  const CourseGradesCacheSnapshot({
    required this.snapshot,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [snapshot, isHydrated];
}
