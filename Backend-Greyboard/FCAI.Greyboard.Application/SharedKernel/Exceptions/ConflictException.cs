// Application/SharedKernel/Exceptions/ConflictException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when there's a conflict with the current state
/// </summary>
public class ConflictException : ApplicationExceptionBase
{
    public string? ConflictingResource { get; }
    public object? ConflictingValue { get; }

    public ConflictException(string message)
        : base(message, "CONFLICT") { }

    public ConflictException(string message, string errorCode)
        : base(message, errorCode) { }

    public ConflictException(string resource, object value, string message)
        : base(message, "CONFLICT")
    {
        ConflictingResource = resource;
        ConflictingValue = value;
    }

    public ConflictException(string message, Exception innerException)
        : base(message, "CONFLICT", innerException) { }

    public static ConflictException ForDuplicate(string resource, string field, object value)
        => new(resource, value, $"A {resource} with {field} '{value}' already exists.");

    public static ConflictException ForDuplicateEmail(string email)
        => new("User", email, $"A user with email '{email}' already exists.");

    public static ConflictException ForConcurrency(string resource)
        => new($"The {resource} was modified by another user. Please refresh and try again.", "CONCURRENCY_CONFLICT");

    public static ConflictException ForState(string resource, string currentState, string requiredState)
        => new($"Cannot perform this action. {resource} is in '{currentState}' state but requires '{requiredState}' state.", "INVALID_STATE");
}