// Application/SharedKernel/Exceptions/ExternalServiceException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when an external service fails
/// </summary>
public class ExternalServiceException : ApplicationExceptionBase
{
    public string ServiceName { get; }
    public int? StatusCode { get; }

    public ExternalServiceException(string serviceName, string message)
        : base(message, "EXTERNAL_SERVICE_ERROR")
    {
        ServiceName = serviceName;
    }

    public ExternalServiceException(string serviceName, string message, int statusCode)
        : base(message, "EXTERNAL_SERVICE_ERROR")
    {
        ServiceName = serviceName;
        StatusCode = statusCode;
    }

    public ExternalServiceException(string serviceName, string message, Exception innerException)
        : base(message, "EXTERNAL_SERVICE_ERROR", innerException)
    {
        ServiceName = serviceName;
    }

    public static ExternalServiceException ServiceUnavailable(string serviceName)
        => new(serviceName, $"{serviceName} service is currently unavailable. Please try again later.");

    public static ExternalServiceException Timeout(string serviceName)
        => new(serviceName, $"Request to {serviceName} timed out.");

    public static ExternalServiceException InvalidResponse(string serviceName, string details)
        => new(serviceName, $"Invalid response from {serviceName}: {details}");
}