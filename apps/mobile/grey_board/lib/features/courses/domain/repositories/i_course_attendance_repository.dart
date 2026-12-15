import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../entities/course_attendance_inputs.dart';

/// Domain repository contract for Course Attendance (Instructor topic/QR/scan
/// management and Student published history + code check-in).
abstract class ICourseAttendanceRepository {
  /// Synchronous 0ms cache seed from encrypted `course_attendance_box`.
  ///
  /// When [isStudentView] is provided, mismatched role snapshots are ignored.
  CourseAttendanceCacheSnapshot? getCachedAttendanceSync(
    String courseId, {
    bool? isStudentView,
  });

  Stream<CourseAttendanceSnapshot> get attendanceUpdates;

  Stream<String> get courseRemovedEvents;

  Future<Either<Failure, CourseAttendanceSnapshot>> getCourseAttendance(
    String courseId, {
    required bool isStudentView,
    bool forceRefresh = false,
  });

  Future<
    Either<
      Failure,
      ({GeneratedAttendanceQr qr, CourseAttendanceSnapshot snapshot})
    >
  >
  generateQrCode(GenerateAttendanceQrInput input);

  Future<Either<Failure, CourseAttendanceSnapshot>> addStudentManually(
    AddStudentAttendanceInput input,
  );

  Future<Either<Failure, CourseAttendanceSnapshot>> removeScan(
    RemoveAttendanceScanInput input,
  );

  Future<Either<Failure, CourseAttendanceSnapshot>> deleteTopic(
    DeleteAttendanceTopicInput input,
  );

  Future<Either<Failure, Unit>> publishGrades(
    PublishAttendanceGradesInput input,
  );

  Future<Either<Failure, Unit>> scanCode(ScanAttendanceCodeInput input);

  void resetHydration();
}
