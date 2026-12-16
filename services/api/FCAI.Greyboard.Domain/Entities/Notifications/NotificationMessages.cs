namespace Greyboard.Domain.Entities.Notifications;

public static class NotificationMessages
{
    public static (string Title, string Message) DeadlineExceededForGrading(string itemTitle, string courseName)
        => ("Grading Required", $"The deadline for '{itemTitle}' in '{courseName}' has passed. Please start grading.");
    
    public static (string Title, string Message) StudentJoinedWaitList(string studentName, string courseName)
        => ("New Waitlist Student", $"'{studentName}' has joined the waitlist for '{courseName}'.");
    
    public static (string Title, string Message) NewAnnouncement(string courseName)
        => ("New Announcement", $"A new announcement has been posted in '{courseName}'.");
    
    public static (string Title, string Message) NewAssignment(string assignmentTitle, string courseName)
        => ("New Assignment", $"A new assignment '{assignmentTitle}' has been posted in '{courseName}'.");
    
    public static (string Title, string Message) NewQuiz(string quizTitle, string courseName)
        => ("New Quiz", $"A new quiz '{quizTitle}' has been posted in '{courseName}'.");
    
    public static (string Title, string Message) AssignmentDeadlineReminder(string assignmentTitle, string courseName)
        => ("Assignment Deadline Reminder", $"The deadline for assignment '{assignmentTitle}' in '{courseName}' is in less than 24 hours.");
    
    public static (string Title, string Message) NewContent(string fileName, string courseName)
        => ("New Course Material", $"New material '{fileName}' has been added to '{courseName}'.");
    
    public static (string Title, string Message) AcceptedInCourse(string courseName)
        => ("Enrollment Accepted", $"Your enrollment request for '{courseName}' has been accepted.");
    
    public static (string Title, string Message) GradePublished(string itemTitle, string courseName)
        => ("Grade Published", $"Grades for '{itemTitle}' in '{courseName}' have been published.");
    
    public static (string Title, string Message) ExternalGradeAdded(string itemTitle, string courseName)
        => ("External Grade Added", $"An external grade for '{itemTitle}' has been added in '{courseName}'.");

    public static (string Title, string Message) AssignedAsInstructor(string courseName)
        => ("Role Update", $"You have been assigned as an instructor in '{courseName}'.");

    public static (string Title, string Message) NewAnnouncementComment(string announcementTitle, string courseName)
        => ("New Comment", $"A new comment was posted on '{announcementTitle}' in '{courseName}'.");

    public static (string Title, string Message) NewAnnouncementReply(string announcementTitle, string courseName)
        => ("New Reply", $"Someone replied to your comment on '{announcementTitle}' in '{courseName}'.");

    public static (string Title, string Message) QuizLaunched(string quizTitle, string courseName)
        => ("Quiz Started", $"The quiz '{quizTitle}' in '{courseName}' is now open.");

    public static (string Title, string Message) NewCalendarEvent(string eventTitle, string courseName)
        => ("New Calendar Event", $"A new event '{eventTitle}' has been scheduled in '{courseName}'.");

    public static (string Title, string Message) GradeUpdated(string itemTitle, string courseName)
        => ("Grade Updated", $"Your grade for '{itemTitle}' in '{courseName}' has been updated.");
}
