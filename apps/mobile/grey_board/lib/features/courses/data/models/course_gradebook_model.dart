import '../../domain/entities/course_gradebook.dart';

class GradeItemModel extends GradeItem {
  const GradeItemModel({
    required super.gradeItemId,
    required super.name,
    required super.totalPoints,
    required super.orderIndex,
    required super.type,
    super.assignmentId,
    super.quizId,
    super.attendanceId,
  });

  factory GradeItemModel.fromJson(Map<String, dynamic> json) {
    return GradeItemModel(
      gradeItemId: _readString(json, 'gradeItemId', 'GradeItemId'),
      name: _readString(json, 'name', 'Name'),
      totalPoints: _parseDouble(json['totalPoints'] ?? json['TotalPoints']),
      orderIndex: _parseInt(json['orderIndex'] ?? json['OrderIndex']),
      type: _parseType(_readString(json, 'type', 'Type')),
      assignmentId: _readNullableString(json, 'assignmentId', 'AssignmentId'),
      quizId: _readNullableString(json, 'quizId', 'QuizId'),
      attendanceId: _readNullableString(json, 'attendanceId', 'AttendanceId'),
    );
  }

  factory GradeItemModel.fromEntity(GradeItem entity) {
    return GradeItemModel(
      gradeItemId: entity.gradeItemId,
      name: entity.name,
      totalPoints: entity.totalPoints,
      orderIndex: entity.orderIndex,
      type: entity.type,
      assignmentId: entity.assignmentId,
      quizId: entity.quizId,
      attendanceId: entity.attendanceId,
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'gradeItemId': gradeItemId,
    'name': name,
    'totalPoints': totalPoints,
    'orderIndex': orderIndex,
    'type': _typeToWire(type),
    if (assignmentId != null) 'assignmentId': assignmentId,
    if (quizId != null) 'quizId': quizId,
    if (attendanceId != null) 'attendanceId': attendanceId,
  };

  GradeItem toEntity() => GradeItem(
    gradeItemId: gradeItemId,
    name: name,
    totalPoints: totalPoints,
    orderIndex: orderIndex,
    type: type,
    assignmentId: assignmentId,
    quizId: quizId,
    attendanceId: attendanceId,
  );

  static GradeItemType _parseType(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'assignment' => GradeItemType.assignment,
      'quiz' => GradeItemType.quiz,
      'attendance' => GradeItemType.attendance,
      'external' => GradeItemType.external,
      _ => GradeItemType.external,
    };
  }

  static String _typeToWire(GradeItemType type) {
    return switch (type) {
      GradeItemType.assignment => 'Assignment',
      GradeItemType.quiz => 'Quiz',
      GradeItemType.attendance => 'Attendance',
      GradeItemType.external => 'External',
    };
  }
}

class StudentGradeRowModel extends StudentGradeRow {
  const StudentGradeRowModel({
    required super.studentUserId,
    super.studentIdInCourse,
    required super.fullName,
    super.grades = const <String, double>{},
    required super.totalScore,
    required super.totalPercentage,
  });

  factory StudentGradeRowModel.fromJson(Map<String, dynamic> json) {
    final rawGrades = json['grades'] ?? json['Grades'];
    final parsedGrades = <String, double>{};
    if (rawGrades is Map) {
      for (final entry in rawGrades.entries) {
        final key = entry.key.toString().trim();
        final value = _parseNullableDouble(entry.value);
        if (key.isNotEmpty && value != null) {
          parsedGrades[key] = value;
        }
      }
    }
    return StudentGradeRowModel(
      studentUserId: _readString(json, 'studentUserId', 'StudentUserId'),
      studentIdInCourse: _readNullableString(
        json,
        'studentIdInCourse',
        'StudentIdInCourse',
      ),
      fullName: _readString(json, 'fullName', 'FullName'),
      grades: Map<String, double>.unmodifiable(parsedGrades),
      totalScore: _parseDouble(json['totalScore'] ?? json['TotalScore']),
      totalPercentage: _parseDouble(
        json['totalPercentage'] ?? json['TotalPercentage'],
      ),
    );
  }

  factory StudentGradeRowModel.fromEntity(StudentGradeRow entity) {
    return StudentGradeRowModel(
      studentUserId: entity.studentUserId,
      studentIdInCourse: entity.studentIdInCourse,
      fullName: entity.fullName,
      grades: Map<String, double>.unmodifiable(entity.grades),
      totalScore: entity.totalScore,
      totalPercentage: entity.totalPercentage,
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'studentUserId': studentUserId,
    if (studentIdInCourse != null) 'studentIdInCourse': studentIdInCourse,
    'fullName': fullName,
    'grades': grades,
    'totalScore': totalScore,
    'totalPercentage': totalPercentage,
  };

  StudentGradeRow toEntity() => StudentGradeRow(
    studentUserId: studentUserId,
    studentIdInCourse: studentIdInCourse,
    fullName: fullName,
    grades: Map<String, double>.unmodifiable(grades),
    totalScore: totalScore,
    totalPercentage: totalPercentage,
  );
}

class CourseGradebookBundleModel {
  static const int currentSchemaVersion = 1;

  final String courseId;
  final bool isStudentView;
  final List<GradeItemModel> gradeItems;
  final List<StudentGradeRowModel> students;
  final double totalMaxPoints;

  const CourseGradebookBundleModel({
    required this.courseId,
    required this.isStudentView,
    required this.gradeItems,
    required this.students,
    required this.totalMaxPoints,
  });

  factory CourseGradebookBundleModel.fromRemoteJson(
    Map<String, dynamic> json, {
    required String courseId,
    required bool isStudentView,
    required String currentUserId,
  }) {
    final rawItems = json['gradeItems'] ?? json['GradeItems'];
    final items = <GradeItemModel>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          final parsed = GradeItemModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
          if (parsed.gradeItemId.isNotEmpty) {
            items.add(parsed);
          }
        }
      }
    }
    items.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final rawStudents = json['students'] ?? json['Students'];
    final normalizedUserId = currentUserId.trim().toLowerCase();
    final students = <StudentGradeRowModel>[];
    if (rawStudents is List) {
      for (final raw in rawStudents) {
        if (raw is Map) {
          final parsed = StudentGradeRowModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
          if (parsed.studentUserId.isEmpty) continue;
          if (isStudentView &&
              (normalizedUserId.isEmpty ||
                  parsed.studentUserId.trim().toLowerCase() !=
                      normalizedUserId)) {
            continue;
          }
          students.add(parsed);
        }
      }
    }

    final totalMaxPoints = _parseDouble(
      json['totalMaxPoints'] ?? json['TotalMaxPoints'],
    );
    return CourseGradebookBundleModel(
      courseId: courseId.trim(),
      isStudentView: isStudentView,
      gradeItems: List<GradeItemModel>.unmodifiable(items),
      students: List<StudentGradeRowModel>.unmodifiable(students),
      totalMaxPoints: totalMaxPoints,
    );
  }

  static CourseGradebookBundleModel? fromLocalJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
  }) {
    final schema = _parseInt(json['_schemaVersion'], fallback: 0);
    if (schema != currentSchemaVersion) return null;

    final rawIsStudent = json['isStudentView'];
    final isStudentView = rawIsStudent is bool ? rawIsStudent : false;
    final courseId = _readString(
      json,
      'courseId',
      'CourseId',
      fallback: fallbackCourseId,
    );
    final rawItems = json['gradeItems'];
    final items = <GradeItemModel>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map) {
          final parsed = GradeItemModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
          if (parsed.gradeItemId.isNotEmpty) {
            items.add(parsed);
          }
        }
      }
    }
    items.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    final rawStudents = json['students'];
    final students = <StudentGradeRowModel>[];
    if (rawStudents is List) {
      for (final raw in rawStudents) {
        if (raw is Map) {
          final parsed = StudentGradeRowModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
          if (parsed.studentUserId.isNotEmpty) {
            students.add(parsed);
          }
        }
      }
    }

    return CourseGradebookBundleModel(
      courseId: courseId,
      isStudentView: isStudentView,
      gradeItems: List<GradeItemModel>.unmodifiable(items),
      students: List<StudentGradeRowModel>.unmodifiable(students),
      totalMaxPoints: _parseDouble(json['totalMaxPoints']),
    );
  }

  factory CourseGradebookBundleModel.fromEntity(
    CourseGradebookSnapshot entity,
  ) {
    return CourseGradebookBundleModel(
      courseId: entity.courseId,
      isStudentView: entity.isStudentView,
      gradeItems: entity.gradeItems
          .map(GradeItemModel.fromEntity)
          .toList(growable: false),
      students: entity.students
          .map(StudentGradeRowModel.fromEntity)
          .toList(growable: false),
      totalMaxPoints: entity.totalMaxPoints,
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'courseId': courseId,
    'isStudentView': isStudentView,
    'gradeItems': gradeItems
        .map((e) => e.toLocalJson())
        .toList(growable: false),
    'students': students.map((e) => e.toLocalJson()).toList(growable: false),
    'totalMaxPoints': totalMaxPoints,
  };

  CourseGradebookSnapshot toEntity() => CourseGradebookSnapshot(
    courseId: courseId,
    isStudentView: isStudentView,
    gradeItems: List<GradeItem>.unmodifiable(
      gradeItems.map((e) => e.toEntity()),
    ),
    students: List<StudentGradeRow>.unmodifiable(
      students.map((e) => e.toEntity()),
    ),
    totalMaxPoints: totalMaxPoints,
  );
}

String _readString(
  Map<String, dynamic> json,
  String camel,
  String pascal, {
  String fallback = '',
}) {
  final raw = json[camel] ?? json[pascal];
  if (raw == null) return fallback;
  return raw.toString().trim();
}

String? _readNullableString(
  Map<String, dynamic> json,
  String camel,
  String pascal,
) {
  final raw = json[camel] ?? json[pascal];
  if (raw == null) return null;
  final str = raw.toString().trim();
  return str.isEmpty ? null : str;
}

int _parseInt(dynamic raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

double _parseDouble(dynamic raw, {double fallback = 0.0}) {
  return _parseNullableDouble(raw) ?? fallback;
}

double? _parseNullableDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}
