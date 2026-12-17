import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/routing/notification_route_resolver.dart';

void main() {
  group('NotificationRouteResolver.resolveRoute', () {
    test('maps all 16 backend enum names to their expected course routes', () {
      const courseId = 'course-42';
      final cases = <String, String?>{
        'DeadlineExceededForGrading': '/courses/$courseId/classwork',
        'StudentJoinedWaitList': '/courses/$courseId/people',
        'NewAnnouncement': '/courses/$courseId/announcements',
        'NewAssignment': '/courses/$courseId/classwork',
        'NewQuiz': '/courses/$courseId/classwork',
        'AssignmentDeadlineReminder': '/courses/$courseId/classwork',
        'NewContent': '/courses/$courseId/content',
        'AcceptedInCourse': '/courses/$courseId',
        'GradePublished': '/courses/$courseId/grades',
        'ExternalGradeAdded': '/courses/$courseId/grades',
        'AssignedAsInstructor': '/courses/$courseId',
        'SystemAnnouncement': null,
        'NewAnnouncementComment': '/courses/$courseId/announcements',
        'QuizLaunched': '/courses/$courseId/classwork',
        'NewCalendarEvent': '/courses/$courseId/calendar',
        'GradeUpdated': '/courses/$courseId/grades',
      };

      for (final entry in cases.entries) {
        expect(
          NotificationRouteResolver.resolveRoute(entry.key, courseId),
          equals(entry.value),
          reason: 'Enum name ${entry.key} failed',
        );
        expect(
          NotificationRouteResolver.resolveRoute(
            '  ${entry.key.toLowerCase()}  ',
            courseId,
          ),
          equals(entry.value),
          reason: 'Lowercase enum name ${entry.key} failed',
        );
      }
    });

    test('maps numeric backend enum strings 1..16 identically', () {
      const courseId = 'c-99';
      final numericCases = <String, String?>{
        '1': '/courses/$courseId/classwork',
        '2': '/courses/$courseId/people',
        '3': '/courses/$courseId/announcements',
        '4': '/courses/$courseId/classwork',
        '5': '/courses/$courseId/classwork',
        '6': '/courses/$courseId/classwork',
        '7': '/courses/$courseId/content',
        '8': '/courses/$courseId',
        '9': '/courses/$courseId/grades',
        '10': '/courses/$courseId/grades',
        '11': '/courses/$courseId',
        '12': null,
        '13': '/courses/$courseId/announcements',
        '14': '/courses/$courseId/classwork',
        '15': '/courses/$courseId/calendar',
        '16': '/courses/$courseId/grades',
      };

      for (final entry in numericCases.entries) {
        expect(
          NotificationRouteResolver.resolveRoute(entry.key, courseId),
          equals(entry.value),
          reason: 'Numeric type ${entry.key} failed',
        );
      }
    });

    test('returns null for missing, blank, or zero-GUID courseId', () {
      expect(
        NotificationRouteResolver.resolveRoute('NewAssignment', null),
        isNull,
      );
      expect(
        NotificationRouteResolver.resolveRoute('NewAssignment', '   '),
        isNull,
      );
      expect(
        NotificationRouteResolver.resolveRoute(
          'QuizLaunched',
          '00000000-0000-0000-0000-000000000000',
        ),
        isNull,
      );
    });

    test('falls back to course root for unknown types with valid courseId and encodes IDs', () {
      expect(
        NotificationRouteResolver.resolveRoute('Unknown', 'c/1 2'),
        equals('/courses/c%2F1%202'),
      );
      expect(
        NotificationRouteResolver.resolveRoute(null, 'c-1'),
        equals('/courses/c-1'),
      );
    });
  });
}
