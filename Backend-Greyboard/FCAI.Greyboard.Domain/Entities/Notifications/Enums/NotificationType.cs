namespace Greyboard.Domain.Entities.Notifications.Enums;

public enum NotificationType
{
    DeadlineExceededForGrading = 1,      // Instructor: Assignment/Quiz deadline exceeded, start grading
    StudentJoinedWaitList = 2,            // Instructor: Student enrolled in waitlist
    NewAnnouncement = 3,                  // Student: New announcement posted
    NewAssignment = 4,                    // Student: New assignment created
    NewQuiz = 5,                          // Student: New quiz created
    AssignmentDeadlineReminder = 6,       // Student: 1 day before assignment deadline
    NewContent = 7,                       // Student: New course material added
    AcceptedInCourse = 8,                 // Student: Accepted from waitlist
    GradePublished = 9,                   // Student: Grade item published (assignment/quiz/attendance)
    ExternalGradeAdded = 10,              // Student: External grade added
    AssignedAsInstructor = 11,            // Instructor: Assigned as an instructor in a course
    SystemAnnouncement = 12               // All: Platform-wide system announcement
}
