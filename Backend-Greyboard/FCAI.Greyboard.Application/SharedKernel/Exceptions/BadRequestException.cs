// Application/SharedKernel/Exceptions/BadRequestException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when the request is invalid
/// </summary>
public class BadRequestException : ApplicationExceptionBase
{
    public IEnumerable<string>? Errors { get; }

    public BadRequestException(string message)
        : base(message, "BAD_REQUEST") { }

    public BadRequestException(string message, string errorCode)
        : base(message, errorCode) { }

    public BadRequestException(string message, IEnumerable<string> errors)
        : base(message, "BAD_REQUEST")
    {
        Errors = errors;
    }

    public BadRequestException(string message, Exception innerException)
        : base(message, "BAD_REQUEST", innerException) { }

    public BadRequestException(string message, string errorCode,
        IDictionary<string, object>? additionalData)
        : base(message, errorCode, additionalData) { }

    public static BadRequestException ForInvalidOperation(string operation, string reason)
        => new($"Cannot perform '{operation}': {reason}");

    public static BadRequestException ForInvalidInput(string inputName, string reason)
        => new($"Invalid input '{inputName}': {reason}", "INVALID_INPUT");

    public static BadRequestException ForMissingRequiredField(string fieldName)
        => new($"Required field '{fieldName}' is missing.", "MISSING_REQUIRED_FIELD");
}