import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/course_live_session_model.dart';
import 'package:grey_board/features/courses/domain/entities/course_live_session.dart';

void main() {
  group('CourseLiveSessionModel', () {
    test(
      'parses backend camelCase & PascalCase JSON with UTC Z normalization',
      () {
        final model = CourseLiveSessionModel.fromJson(const {
          'Id': 's1',
          'CourseId': 'c1',
          'Title': 'Week 5 Lecture',
          'Description': 'Distributed Consensus',
          'RoomName': 'Greyboard-c1-abc123',
          'Status': 'Live',
          'ScheduledAt': '2026-12-17T10:00:00',
          'StartedAt': '2026-12-17T10:02:00Z',
          'IsStrictProtected': 1,
          'EnableWatermark': 'true',
          'AllowStudentRecording': '0',
          'ViolationCount': 2,
          'CreatedOn': '2026-12-17T09:00:00',
        });

        expect(model.id, 's1');
        expect(model.courseId, 'c1');
        expect(model.title, 'Week 5 Lecture');
        expect(model.description, 'Distributed Consensus');
        expect(model.roomName, 'Greyboard-c1-abc123');
        expect(model.status, LiveSessionStatus.live);
        expect(model.scheduledAtUtc, DateTime.utc(2026, 12, 17, 10, 0));
        expect(model.startedAtUtc, DateTime.utc(2026, 12, 17, 10, 2));
        expect(model.isStrictProtected, isTrue);
        expect(model.enableWatermark, isTrue);
        expect(model.allowStudentRecording, isFalse);
        expect(model.violationCount, 2);
        expect(model.createdOnUtc, DateTime.utc(2026, 12, 17, 9, 0));
      },
    );

    test('round-trips toLocalJson with _schemaVersion 1 and rejects mismatched schema', () {
      final model = CourseLiveSessionModel(
        id: 's1',
        courseId: 'c1',
        title: 'Lecture 1',
        roomName: 'room-1',
        status: LiveSessionStatus.scheduled,
        isStrictProtected: false,
        enableWatermark: true,
        allowStudentRecording: false,
        createdOnUtc: DateTime.utc(2026, 12, 17, 8),
      );

      final local = model.toLocalJson();
      expect(local['_schemaVersion'], 1);

      final restored = CourseLiveSessionModel.fromLocalJson(local);
      expect(restored, equals(model));

      final badSchema = Map<String, dynamic>.from(local)
        ..['_schemaVersion'] = 99;
      expect(CourseLiveSessionModel.fromLocalJson(badSchema), isNull);
    });
  });

  group('JoinLiveSessionInfoModel & LiveSessionViolationModel', () {
    test('parses JoinLiveSessionInfoModel with JaaS domain fallback', () {
      final join = JoinLiveSessionInfoModel.fromJson(const {
        'sessionId': 's1',
        'title': 'Live Lecture',
        'jitsiDomain': '8x8.vc',
        'roomName': 'app-id/Greyboard-c1-123',
        'jwt': 'eyJhbGciOiJSUzI1NiJ9.payload.sig',
        'isModerator': false,
        'displayName': 'Sara Ahmed',
        'email': 'sara@fcai.edu',
        'studentIdInCourse': '2022001',
        'isStrictProtected': true,
        'enableWatermark': true,
        'allowStudentRecording': false,
        'watermarkText': 'Sara Ahmed • ID: 2022001 • sara@fcai.edu',
      });

      expect(join.jitsiDomain, '8x8.vc');
      expect(join.jwt, isNotNull);
      expect(join.isModerator, isFalse);
      expect(join.isStrictProtected, isTrue);
      expect(join.enableWatermark, isTrue);
      expect(join.watermarkText, contains('2022001'));
    });

    test('parses LiveSessionViolationModel enum variants safely', () {
      final v = LiveSessionViolationModel.fromJson(const {
        'id': 'v1',
        'liveSessionId': 's1',
        'userId': 'u1',
        'userFullName': 'Omar Ali',
        'studentIdInCourse': '2022999',
        'violationType': 'ScreenCaptureAttempt',
        'details': 'iOS capture detected',
        'clientPlatform': 'FlutteriOS',
        'occurredAt': '2026-12-17T11:00:00',
      });

      expect(v.violationType, LiveSessionViolationType.screenCaptureAttempt);
      expect(v.clientPlatform, 'FlutteriOS');
      expect(v.occurredAtUtc, DateTime.utc(2026, 12, 17, 11, 0));
    });
  });
}
