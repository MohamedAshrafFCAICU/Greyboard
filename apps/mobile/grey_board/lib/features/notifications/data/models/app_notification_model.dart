import '../../../../core/utils/calendar_grid_helper.dart';
import '../../domain/entities/app_notification.dart';

class AppNotificationModel extends AppNotification {
  static const int currentSchemaVersion = 1;

  const AppNotificationModel({
    required super.id,
    required super.userId,
    required super.courseId,
    required super.courseName,
    required super.type,
    required super.title,
    required super.message,
    required super.isRead,
    required super.createdOn,
    super.resourceId,
  });

  factory AppNotificationModel.fromEntity(AppNotification entity) {
    return AppNotificationModel(
      id: entity.id,
      userId: entity.userId,
      courseId: entity.courseId,
      courseName: entity.courseName,
      type: entity.type,
      title: entity.title,
      message: entity.message,
      isRead: entity.isRead,
      resourceId: entity.resourceId,
      createdOn: entity.createdOn,
    );
  }

  static AppNotificationModel? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['Id'])?.toString().trim() ?? '';
    if (id.isEmpty) return null;

    final userId = (json['userId'] ?? json['UserId'])?.toString().trim() ?? '';
    final courseId =
        (json['courseId'] ?? json['CourseId'])?.toString().trim() ?? '';
    final courseName =
        (json['courseName'] ?? json['CourseName'])?.toString().trim() ?? '';
    final title = (json['title'] ?? json['Title'])?.toString().trim() ?? '';
    final message =
        (json['message'] ?? json['Message'])?.toString().trim() ?? '';
    final resourceIdRaw = (json['resourceId'] ?? json['ResourceId'])
        ?.toString()
        .trim();
    final resourceId = (resourceIdRaw == null || resourceIdRaw.isEmpty)
        ? null
        : resourceIdRaw;

    final createdOn =
        CalendarGridHelper.parseUtcTimestamp(
          json['createdOn'] ?? json['CreatedOn'],
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

    return AppNotificationModel(
      id: id,
      userId: userId,
      courseId: courseId,
      courseName: courseName,
      type: parseType(json['type'] ?? json['Type']),
      title: title,
      message: message,
      isRead: _parseBool(json['isRead'] ?? json['IsRead']),
      resourceId: resourceId,
      createdOn: createdOn,
    );
  }

  static AppNotificationModel? fromLocalJson(Map<String, dynamic> json) =>
      fromJson(json);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'userId': userId,
    'courseId': courseId,
    'courseName': courseName,
    'type': typeToWireString(type),
    'title': title,
    'message': message,
    'isRead': isRead,
    'resourceId': resourceId,
    'createdOn': createdOn.toUtc().toIso8601String(),
  };

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    ...toJson(),
  };

  static AppNotificationType parseType(dynamic raw) {
    if (raw is int) {
      return switch (raw) {
        1 => AppNotificationType.deadlineExceededForGrading,
        2 => AppNotificationType.studentJoinedWaitList,
        3 => AppNotificationType.newAnnouncement,
        4 => AppNotificationType.newAssignment,
        5 => AppNotificationType.newQuiz,
        6 => AppNotificationType.assignmentDeadlineReminder,
        7 => AppNotificationType.newContent,
        8 => AppNotificationType.acceptedInCourse,
        9 => AppNotificationType.gradePublished,
        10 => AppNotificationType.externalGradeAdded,
        11 => AppNotificationType.assignedAsInstructor,
        12 => AppNotificationType.systemAnnouncement,
        13 => AppNotificationType.newAnnouncementComment,
        14 => AppNotificationType.quizLaunched,
        15 => AppNotificationType.newCalendarEvent,
        16 => AppNotificationType.gradeUpdated,
        _ => AppNotificationType.unknown,
      };
    }

    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'deadlineexceededforgrading' =>
        AppNotificationType.deadlineExceededForGrading,
      'studentjoinedwaitlist' => AppNotificationType.studentJoinedWaitList,
      'newannouncement' => AppNotificationType.newAnnouncement,
      'newassignment' => AppNotificationType.newAssignment,
      'newquiz' => AppNotificationType.newQuiz,
      'assignmentdeadlinereminder' =>
        AppNotificationType.assignmentDeadlineReminder,
      'newcontent' => AppNotificationType.newContent,
      'acceptedincourse' => AppNotificationType.acceptedInCourse,
      'gradepublished' => AppNotificationType.gradePublished,
      'externalgradeadded' => AppNotificationType.externalGradeAdded,
      'assignedasinstructor' => AppNotificationType.assignedAsInstructor,
      'systemannouncement' => AppNotificationType.systemAnnouncement,
      'newannouncementcomment' => AppNotificationType.newAnnouncementComment,
      'quizlaunched' => AppNotificationType.quizLaunched,
      'newcalendarevent' => AppNotificationType.newCalendarEvent,
      'gradeupdated' => AppNotificationType.gradeUpdated,
      _ =>
        int.tryParse(normalized) != null
            ? parseType(int.parse(normalized))
            : AppNotificationType.unknown,
    };
  }

  static String typeToWireString(AppNotificationType type) {
    return switch (type) {
      AppNotificationType.deadlineExceededForGrading =>
        'DeadlineExceededForGrading',
      AppNotificationType.studentJoinedWaitList => 'StudentJoinedWaitList',
      AppNotificationType.newAnnouncement => 'NewAnnouncement',
      AppNotificationType.newAssignment => 'NewAssignment',
      AppNotificationType.newQuiz => 'NewQuiz',
      AppNotificationType.assignmentDeadlineReminder =>
        'AssignmentDeadlineReminder',
      AppNotificationType.newContent => 'NewContent',
      AppNotificationType.acceptedInCourse => 'AcceptedInCourse',
      AppNotificationType.gradePublished => 'GradePublished',
      AppNotificationType.externalGradeAdded => 'ExternalGradeAdded',
      AppNotificationType.assignedAsInstructor => 'AssignedAsInstructor',
      AppNotificationType.systemAnnouncement => 'SystemAnnouncement',
      AppNotificationType.newAnnouncementComment => 'NewAnnouncementComment',
      AppNotificationType.quizLaunched => 'QuizLaunched',
      AppNotificationType.newCalendarEvent => 'NewCalendarEvent',
      AppNotificationType.gradeUpdated => 'GradeUpdated',
      AppNotificationType.unknown => 'Unknown',
    };
  }

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final s = raw?.toString().trim().toLowerCase();
    return s == 'true' || s == '1';
  }
}
