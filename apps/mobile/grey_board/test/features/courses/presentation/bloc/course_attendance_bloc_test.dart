import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance.dart';
import 'package:grey_board/features/courses/domain/entities/course_attendance_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_attendance_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/add_student_attendance_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_attendance_topic_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/generate_attendance_qr_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_attendance_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/publish_attendance_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/remove_attendance_scan_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/scan_attendance_code_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_attendance_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_attendance_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_attendance_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAttendanceRepo extends Mock implements ICourseAttendanceRepository {}

void main() {
  late _MockAttendanceRepo repo;
  late StreamController<CourseAttendanceSnapshot> updates;
  late StreamController<String> removedEvents;

  const sampleTopicsSnapshot = CourseAttendanceSnapshot(
    courseId: 'c1',
    isStudentView: false,
    topics: [
      AttendanceTopic(
        id: 'a1',
        topicName: 'Lecture 1',
        totalNumberOfAttendedStudents: 1,
        totalPoints: 5,
        scans: [
          AttendanceScan(
            scanId: 's1',
            studentUserId: 'u1',
            studentIdInCourse: 'S1',
            studentFullName: 'Omar Ali',
          ),
        ],
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const GenerateAttendanceQrInput(
        courseId: 'c1',
        topicName: 'Lec 1',
        durationInMinutes: 15,
      ),
    );
    registerFallbackValue(
      const ScanAttendanceCodeInput(courseId: 'c1', code: 'ABCD2345'),
    );
    registerFallbackValue(
      const DeleteAttendanceTopicInput(courseId: 'c1', attendanceId: 'a1'),
    );
    registerFallbackValue(
      const PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a1'),
    );
  });

  setUp(() {
    repo = _MockAttendanceRepo();
    updates = StreamController<CourseAttendanceSnapshot>.broadcast();
    removedEvents = StreamController<String>.broadcast();
    when(() => repo.attendanceUpdates).thenAnswer((_) => updates.stream);
    when(() => repo.courseRemovedEvents)
        .thenAnswer((_) => removedEvents.stream);
    when(
      () => repo.getCachedAttendanceSync(
        'c1',
        isStudentView: any(named: 'isStudentView'),
      ),
    ).thenReturn(null);
  });

  tearDown(() async {
    await updates.close();
    await removedEvents.close();
  });

  CourseAttendanceBloc buildBloc({bool? initialIsStudentView}) {
    return CourseAttendanceBloc(
      courseId: 'c1',
      initialIsStudentView: initialIsStudentView,
      repository: repo,
      getCourseAttendanceUseCase: GetCourseAttendanceUseCase(repo),
      generateAttendanceQrUseCase: GenerateAttendanceQrUseCase(repo),
      addStudentAttendanceUseCase: AddStudentAttendanceUseCase(repo),
      removeAttendanceScanUseCase: RemoveAttendanceScanUseCase(repo),
      deleteAttendanceTopicUseCase: DeleteAttendanceTopicUseCase(repo),
      publishAttendanceGradesUseCase: PublishAttendanceGradesUseCase(repo),
      scanAttendanceCodeUseCase: ScanAttendanceCodeUseCase(repo),
    );
  }

  test('seeds state at 0ms when cache is present', () {
    when(() => repo.getCachedAttendanceSync('c1', isStudentView: false))
        .thenReturn(
          const CourseAttendanceCacheSnapshot(
            snapshot: sampleTopicsSnapshot,
            isHydrated: true,
          ),
        );

    final bloc = buildBloc(initialIsStudentView: false);
    addTearDown(bloc.close);

    expect(bloc.state.status, CourseAttendanceStatus.loaded);
    expect(bloc.state.topics, hasLength(1));
    expect(bloc.state.badgeCount, 1);
  });

  blocTest<CourseAttendanceBloc, CourseAttendanceState>(
    'suppresses passive offline failure when cached content is already visible',
    build: () {
      when(() => repo.getCachedAttendanceSync('c1', isStudentView: false))
          .thenReturn(
            const CourseAttendanceCacheSnapshot(
              snapshot: sampleTopicsSnapshot,
              isHydrated: true,
            ),
          );
      when(
        () => repo.getCourseAttendance(
          'c1',
          isStudentView: false,
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => const Left(NetworkFailure()));
      return buildBloc(initialIsStudentView: false);
    },
    act: (b) =>
        b.add(const CourseAttendanceLoadRequested(isStudentView: false)),
    expect: () => [
      isA<CourseAttendanceState>().having(
        (s) => s.isRefreshing,
        'isRefreshing',
        true,
      ),
      isA<CourseAttendanceState>()
          .having((s) => s.isRefreshing, 'isRefreshing', false)
          .having((s) => s.actionError, 'actionError', isNull),
    ],
  );

  blocTest<CourseAttendanceBloc, CourseAttendanceState>(
    'generateQr sets activeQr and CourseAttendanceActiveQrCleared clears it',
    build: () {
      when(() => repo.generateQrCode(any())).thenAnswer(
        (_) async => Right((
          qr: GeneratedAttendanceQr(
            qrCodeId: 'qr1',
            generatedCode: 'ABCD2345',
            expiresAtUtc: DateTime.utc(2026, 12, 15, 19, 0),
            durationInMinutes: 15,
            attendanceId: 'a1',
            topicName: 'Lecture 1',
          ),
          snapshot: sampleTopicsSnapshot,
        )),
      );
      return buildBloc();
    },
    act: (b) async {
      b.add(
        const CourseAttendanceGenerateQrRequested(
          GenerateAttendanceQrInput(
            courseId: 'c1',
            topicName: 'Lecture 1',
            durationInMinutes: 15,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      b.add(const CourseAttendanceActiveQrCleared());
    },
    expect: () => [
      isA<CourseAttendanceState>().having(
        (s) => s.isGeneratingQr,
        'isGeneratingQr',
        true,
      ),
      isA<CourseAttendanceState>()
          .having((s) => s.isGeneratingQr, 'isGeneratingQr', false)
          .having((s) => s.activeQr?.generatedCode, 'activeQr', 'ABCD2345'),
      isA<CourseAttendanceState>().having(
        (s) => s.activeQr,
        'activeQr',
        isNull,
      ),
    ],
  );

  blocTest<CourseAttendanceBloc, CourseAttendanceState>(
    'scanCode emits checkedIn mutation on success',
    build: () {
      when(() => repo.scanCode(any()))
          .thenAnswer((_) async => const Right(unit));
      return buildBloc();
    },
    act: (b) => b.add(
      const CourseAttendanceScanCodeRequested(
        ScanAttendanceCodeInput(courseId: 'c1', code: 'ABCD2345'),
      ),
    ),
    expect: () => [
      isA<CourseAttendanceState>().having(
        (s) => s.isCheckingIn,
        'isCheckingIn',
        true,
      ),
      isA<CourseAttendanceState>()
          .having((s) => s.isCheckingIn, 'isCheckingIn', false)
          .having(
            (s) => s.lastMutation,
            'lastMutation',
            CourseAttendanceMutationKind.checkedIn,
          ),
    ],
  );

  blocTest<CourseAttendanceBloc, CourseAttendanceState>(
    'deleteTopic emits accessRevoked when repository returns CourseAccessRevokedFailure',
    build: () {
      when(() => repo.deleteTopic(any())).thenAnswer(
        (_) async => const Left(CourseAccessRevokedFailure('Revoked')),
      );
      return buildBloc();
    },
    act: (b) => b.add(
      const CourseAttendanceDeleteTopicRequested(
        DeleteAttendanceTopicInput(courseId: 'c1', attendanceId: 'a1'),
      ),
    ),
    expect: () => [
      isA<CourseAttendanceState>().having(
        (s) => s.busyTopicIds.contains('a1'),
        'busy',
        true,
      ),
      isA<CourseAttendanceState>().having(
        (s) => s.accessRevoked,
        'accessRevoked',
        true,
      ),
    ],
  );

  blocTest<CourseAttendanceBloc, CourseAttendanceState>(
    'publishGrades emits gradesPublished and reflects stream update with isPublished true',
    build: () {
      when(() => repo.publishGrades(any())).thenAnswer((_) async {
        updates.add(
          CourseAttendanceSnapshot(
            courseId: 'c1',
            isStudentView: false,
            topics: [
              sampleTopicsSnapshot.topics.first.copyWith(isPublished: true),
            ],
          ),
        );
        return const Right(unit);
      });
      return buildBloc();
    },
    act: (b) => b.add(
      const CourseAttendancePublishGradesRequested(
        PublishAttendanceGradesInput(courseId: 'c1', attendanceId: 'a1'),
      ),
    ),
    expect: () => [
      isA<CourseAttendanceState>().having(
        (s) => s.busyTopicIds.contains('a1'),
        'busy',
        true,
      ),
      isA<CourseAttendanceState>()
          .having((s) => s.busyTopicIds.contains('a1'), 'busy', false)
          .having(
            (s) => s.lastMutation,
            'lastMutation',
            CourseAttendanceMutationKind.gradesPublished,
          ),
      isA<CourseAttendanceState>().having(
        (s) => s.topics.single.isPublished,
        'isPublished',
        true,
      ),
    ],
  );
}
