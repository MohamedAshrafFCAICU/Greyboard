import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_attendance.dart';
import '../entities/course_attendance_inputs.dart';
import '../repositories/i_course_attendance_repository.dart';

class GenerateAttendanceQrUseCase {
  final ICourseAttendanceRepository repository;

  const GenerateAttendanceQrUseCase(this.repository);

  Future<
    Either<
      Failure,
      ({GeneratedAttendanceQr qr, CourseAttendanceSnapshot snapshot})
    >
  >
  call(GenerateAttendanceQrInput input) => repository.generateQrCode(input);
}
