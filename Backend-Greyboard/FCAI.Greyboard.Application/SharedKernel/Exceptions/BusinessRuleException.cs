// Application/SharedKernel/Exceptions/BusinessRuleException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when a business rule is violated
/// </summary>
public class BusinessRuleException : ApplicationExceptionBase
{
    public string RuleName { get; }
    public string? EntityType { get; }
    public object? EntityId { get; }

    public BusinessRuleException(string ruleName, string message)
        : base(message, "BUSINESS_RULE_VIOLATION")
    {
        RuleName = ruleName;
    }

    public BusinessRuleException(string ruleName, string message, string entityType, object? entityId)
        : base(message, "BUSINESS_RULE_VIOLATION")
    {
        RuleName = ruleName;
        EntityType = entityType;
        EntityId = entityId;
    }

    public BusinessRuleException(string ruleName, string message, Exception innerException)
        : base(message, "BUSINESS_RULE_VIOLATION", innerException)
    {
        RuleName = ruleName;
    }

    public static BusinessRuleException EnrollmentClosed(int courseId)
        => new("EnrollmentClosed", $"Enrollment for course {courseId} is closed.", "Course", courseId);

    public static BusinessRuleException MaxEnrollmentReached(int courseId, int maxCapacity)
        => new("MaxEnrollmentReached", $"Course {courseId} has reached maximum capacity of {maxCapacity} students.", "Course", courseId);

    public static BusinessRuleException DeadlinePassed(string resourceType, object resourceId)
        => new("DeadlinePassed", $"The deadline for {resourceType} {resourceId} has passed.", resourceType, resourceId);

    public static BusinessRuleException SubmissionNotAllowed(string reason)
        => new("SubmissionNotAllowed", $"Submission is not allowed: {reason}");

    public static BusinessRuleException InsufficientPermissions(string operation)
        => new("InsufficientPermissions", $"You don't have sufficient permissions to {operation}.");
}