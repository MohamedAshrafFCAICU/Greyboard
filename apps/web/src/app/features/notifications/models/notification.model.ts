export type NotificationType =
  | 'DeadlineExceededForGrading'
  | 'StudentJoinedWaitList'
  | 'NewAnnouncement'
  | 'NewAssignment'
  | 'NewQuiz'
  | 'AssignmentDeadlineReminder'
  | 'NewContent'
  | 'AcceptedInCourse'
  | 'GradePublished'
  | 'ExternalGradeAdded'
  | 'AssignedAsInstructor'
  | 'SystemAnnouncement'
  | 'NewAnnouncementComment'
  | 'QuizLaunched'
  | 'NewCalendarEvent'
  | 'GradeUpdated';

export interface NotificationResponse {
  id: string;
  userId: string;
  courseId: string;
  courseName: string;
  type: NotificationType;
  title: string;
  message: string;
  isRead: boolean;
  resourceId: string;
  createdOn: string;
}
