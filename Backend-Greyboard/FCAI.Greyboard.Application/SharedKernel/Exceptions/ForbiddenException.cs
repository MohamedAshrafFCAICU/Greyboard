// Application/SharedKernel/Exceptions/ForbiddenException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when user doesn't have permission to access a resource
/// </summary>
public class ForbiddenException : ApplicationExceptionBase
{
    public string? Resource { get; }
    public string? RequiredPermission { get; }

    public ForbiddenException()
        : base("You do not have permission to access this resource.", "FORBIDDEN") { }

    public ForbiddenException(string message)
        : base(message, "FORBIDDEN") { }

    public ForbiddenException(string resource, string requiredPermission)
        : base($"Access to '{resource}' requires '{requiredPermission}' permission.", "FORBIDDEN")
    {
        Resource = resource;
        RequiredPermission = requiredPermission;
    }

    public ForbiddenException(string message, Exception innerException)
        : base(message, "FORBIDDEN", innerException) { }

    public static ForbiddenException ForResource(string resource)
        => new($"You do not have permission to access '{resource}'.");

    public static ForbiddenException ForOperation(string operation)
        => new($"You do not have permission to perform '{operation}'.");

    public static ForbiddenException ForRole(string requiredRole)
        => new($"This action requires the '{requiredRole}' role.");

    public static ForbiddenException AccountLocked()
        => new("Your account has been locked. Please contact support.");

    public static ForbiddenException AccountInactive()
        => new("Your account is inactive. Please contact support.");
}