namespace Greyboard.Domain.Entities.Admin.Enums;

public enum AuditAction
{
    Create,
    Update,
    Delete,
    Login,
    Logout,
    LoginFailed,
    PasswordChange,
    PasswordReset,
    EmailChange,
    RoleChange,
    AccountDeactivate,
    AccountReactivate,
    AccountDelete,
    SessionRevoke,
    CourseArchive,
    CourseActivate,
    CourseTransfer,
    CourseDelete,
    EnrollmentOverride,
    SystemAnnouncementCreate,
    SystemAnnouncementUpdate,
    SystemAnnouncementDelete,
    ForcePasswordReset,
    BulkAction
}
