import 'package:equatable/equatable.dart';

/// Backend-aligned notification categories (`NotificationType.cs` + fallback).
enum AppNotificationType {
  deadlineExceededForGrading,
  studentJoinedWaitList,
  newAnnouncement,
  newAssignment,
  newQuiz,
  assignmentDeadlineReminder,
  newContent,
  acceptedInCourse,
  gradePublished,
  externalGradeAdded,
  assignedAsInstructor,
  systemAnnouncement,
  newAnnouncementComment,
  quizLaunched,
  newCalendarEvent,
  gradeUpdated,
  unknown,
}

/// Pure-Dart domain entity representing an in-app user notification.
class AppNotification extends Equatable {
  final String id;
  final String userId;
  final String courseId;
  final String courseName;
  final AppNotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final String? resourceId;
  final DateTime createdOn;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.courseName,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdOn,
    this.resourceId,
  });

  bool get isSystem => type == AppNotificationType.systemAnnouncement;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      courseId: courseId,
      courseName: courseName,
      type: type,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      resourceId: resourceId,
      createdOn: createdOn,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    courseId,
    courseName,
    type,
    title,
    message,
    isRead,
    resourceId,
    createdOn,
  ];
}
