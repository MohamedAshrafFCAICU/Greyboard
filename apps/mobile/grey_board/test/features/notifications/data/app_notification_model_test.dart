import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/notifications/data/models/app_notification_model.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:grey_board/features/notifications/presentation/utils/notification_ui_helper.dart';

void main() {
  group('AppNotificationModel', () {
    test('parses all 16 backend NotificationType string and int values plus unknown', () {
      const expected = <String, AppNotificationType>{
        'DeadlineExceededForGrading':
            AppNotificationType.deadlineExceededForGrading,
        'StudentJoinedWaitList': AppNotificationType.studentJoinedWaitList,
        'NewAnnouncement': AppNotificationType.newAnnouncement,
        'NewAssignment': AppNotificationType.newAssignment,
        'NewQuiz': AppNotificationType.newQuiz,
        'AssignmentDeadlineReminder':
            AppNotificationType.assignmentDeadlineReminder,
        'NewContent': AppNotificationType.newContent,
        'AcceptedInCourse': AppNotificationType.acceptedInCourse,
        'GradePublished': AppNotificationType.gradePublished,
        'ExternalGradeAdded': AppNotificationType.externalGradeAdded,
        'AssignedAsInstructor': AppNotificationType.assignedAsInstructor,
        'SystemAnnouncement': AppNotificationType.systemAnnouncement,
        'NewAnnouncementComment': AppNotificationType.newAnnouncementComment,
        'QuizLaunched': AppNotificationType.quizLaunched,
        'NewCalendarEvent': AppNotificationType.newCalendarEvent,
        'GradeUpdated': AppNotificationType.gradeUpdated,
      };

      var index = 1;
      for (final entry in expected.entries) {
        expect(AppNotificationModel.parseType(entry.key), entry.value);
        expect(
          AppNotificationModel.parseType(entry.key.toLowerCase()),
          entry.value,
        );
        expect(AppNotificationModel.parseType(index), entry.value);
        index++;
      }

      expect(
        AppNotificationModel.parseType('FutureType'),
        AppNotificationType.unknown,
      );
      expect(AppNotificationModel.parseType(999), AppNotificationType.unknown);
    });

    test('parses UTC createdOn defensively when Z suffix is omitted', () {
      final model = AppNotificationModel.fromJson(<String, dynamic>{
        'id': 'n-1',
        'userId': 'u-1',
        'courseId': 'c-1',
        'courseName': 'Algorithms',
        'type': 'NewCalendarEvent',
        'title': 'New Lecture',
        'message': 'Room 302',
        'isRead': 0,
        'resourceId': 'e-1',
        'createdOn': '2026-12-16T10:30:00',
      });

      expect(model, isNotNull);
      expect(model!.type, AppNotificationType.newCalendarEvent);
      expect(model.isRead, isFalse);
      expect(model.createdOn.isUtc, isTrue);
      expect(model.createdOn, DateTime.utc(2026, 12, 16, 10, 30));

      final local = model.toLocalJson();
      expect(local['_schemaVersion'], 1);
      final roundTrip = AppNotificationModel.fromLocalJson(local);
      expect(roundTrip, equals(model));
    });
  });

  group('NotificationUiHelper.resolveRoute', () {
    AppNotification make(AppNotificationType type, {String courseId = 'c-1'}) =>
        AppNotification(
          id: 'n1',
          userId: 'u1',
          courseId: courseId,
          courseName: 'CS101',
          type: type,
          title: 'T',
          message: 'M',
          isRead: false,
          createdOn: DateTime.utc(2026, 12, 16),
        );

    test('maps every notification type to the matching workspace tab', () {
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.newAnnouncement),
        ),
        '/courses/c-1/announcements',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.newAnnouncementComment),
        ),
        '/courses/c-1/announcements',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.quizLaunched),
        ),
        '/courses/c-1/classwork',
      );
      expect(
        NotificationUiHelper.resolveRoute(make(AppNotificationType.newContent)),
        '/courses/c-1/content',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.studentJoinedWaitList),
        ),
        '/courses/c-1/people',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.newCalendarEvent),
        ),
        '/courses/c-1/calendar',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.gradeUpdated),
        ),
        '/courses/c-1/grades',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.acceptedInCourse),
        ),
        '/courses/c-1',
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(AppNotificationType.systemAnnouncement),
        ),
        isNull,
      );
      expect(
        NotificationUiHelper.resolveRoute(
          make(
            AppNotificationType.newAssignment,
            courseId: '00000000-0000-0000-0000-000000000000',
          ),
        ),
        isNull,
      );
    });
  });
}
