// Application.Abstractions/SharedKernel/Constants/SystemConstants.cs
namespace Greyboard.Application.Abstractions.SharedKernel.Constants;

/// <summary>
/// System-wide constants
/// </summary>
public static class SystemConstants
{
    public const string SystemUser = "System";
    public const string AnonymousUser = "Anonymous";

    public static class ClaimTypes
    {
        public const string UserId = "uid";
        public const string UserName = "username";
        public const string UserFullName = "fullname";
        public const string Email = "email";
        public const string Role = "role";
        public const string Permissions = "permissions";
        public const string SessionId = "sid";
    }

    public static class Roles
    {
        public const string Admin = "Admin";
        public const string User = "User";
        public const string Instructor = "Instructor";
        public const string Student = "Student";
        public const string TeachingAssistant = "TeachingAssistant";
    }

    public static class FileStorage
    {
        public const string UploadPrefix = "uploads";
        public const string TemporaryContainer = "temp";
        public const string CourseMaterialsContainer = "course-materials";
        public const string AssignmentsContainer = "assignments";
        public const string SubmissionsContainer = "submissions";
        public const string ProfilePicturesContainer = "profile-pictures";
        public const string AttachmentsContainer = "attachments";

        public const long MaxFileSizeBytes = 50 * 1024 * 1024; // 50MB
        public const long MaxProfilePictureSizeBytes = 5 * 1024 * 1024; // 5MB
        public const long MaxVideoSizeBytes = 500 * 1024 * 1024; // 500MB
    }

    public static class AllowedFileExtensions
    {
        public static readonly string[] Documents = [".pdf", ".doc", ".docx", ".ppt", ".pptx", ".xls", ".xlsx", ".txt"];
        public static readonly string[] Images = [".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp"];
        public static readonly string[] Videos = [".mp4", ".avi", ".mov", ".wmv", ".webm"];
        public static readonly string[] Audio = [".mp3", ".wav", ".ogg", ".m4a"];
        public static readonly string[] Archives = [".zip", ".rar", ".7z"];
        public static readonly string[] Code = [".cs", ".js", ".ts", ".py", ".java", ".cpp", ".c", ".html", ".css", ".json", ".xml"];
    }
}
