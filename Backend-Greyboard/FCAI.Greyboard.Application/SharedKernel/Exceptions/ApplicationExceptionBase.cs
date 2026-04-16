// Application/SharedKernel/Exceptions/ApplicationExceptionBase.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Base exception for all application-level exceptions
/// </summary>
public abstract class ApplicationExceptionBase : Exception
{
    public string? ErrorCode { get; }
    public IDictionary<string, object>? AdditionalData { get; }
    public DateTime OccurredAt { get; } = DateTime.UtcNow;

    protected ApplicationExceptionBase(string message)
        : base(message) { }

    protected ApplicationExceptionBase(string message, string? errorCode)
        : base(message)
    {
        ErrorCode = errorCode;
    }

    protected ApplicationExceptionBase(string message, Exception innerException)
        : base(message, innerException) { }

    protected ApplicationExceptionBase(string message, string? errorCode, Exception innerException)
        : base(message, innerException)
    {
        ErrorCode = errorCode;
    }

    protected ApplicationExceptionBase(string message, string? errorCode,
        IDictionary<string, object>? additionalData) : base(message)
    {
        ErrorCode = errorCode;
        AdditionalData = additionalData;
    }

    protected ApplicationExceptionBase(string message, string? errorCode,
        IDictionary<string, object>? additionalData, Exception innerException)
        : base(message, innerException)
    {
        ErrorCode = errorCode;
        AdditionalData = additionalData;
    }
}