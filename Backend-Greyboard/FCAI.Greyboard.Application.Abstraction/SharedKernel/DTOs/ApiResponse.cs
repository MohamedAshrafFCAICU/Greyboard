// Application.Abstractions/SharedKernel/DTOs/ApiResponse.cs
using System.Text.Json;
using System.Text.Json.Serialization;

namespace Greyboard.Application.Abstractions.SharedKernel.DTOs;

/// <summary>
/// Base API response wrapper
/// </summary>
public class ApiResponse
{
    public int StatusCode { get; set; }
    public bool Success { get; set; }
    public string? Message { get; set; }
    public DateTime Timestamp { get; set; } = DateTime.UtcNow;
    public string? TraceId { get; set; }

    public ApiResponse(int statusCode, string? message = null)
    {
        StatusCode = statusCode;
        Success = statusCode >= 200 && statusCode < 300;
        Message = message ?? GetDefaultMessageForStatusCode(statusCode);
    }

    private static string GetDefaultMessageForStatusCode(int statusCode)
    {
        return statusCode switch
        {
            200 => "Success",
            201 => "Resource created successfully",
            204 => "No content",
            400 => "Bad request",
            401 => "Unauthorized",
            403 => "Forbidden",
            404 => "Resource not found",
            405 => "Method not allowed",
            409 => "Conflict",
            422 => "Unprocessable entity",
            429 => "Too many requests",
            500 => "Internal server error",
            502 => "Bad gateway",
            503 => "Service unavailable",
            _ => "An error occurred"
        };
    }

    public override string ToString() => JsonSerializer.Serialize(this, new JsonSerializerOptions
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    });
}

/// <summary>
/// API response with data payload
/// </summary>
public class ApiResponse<T> : ApiResponse
{
    public T? Data { get; set; }

    public ApiResponse(int statusCode, T? data = default, string? message = null)
        : base(statusCode, message)
    {
        Data = data;
    }

    public static ApiResponse<T> SuccessResponse(T data, string? message = null)
        => new(200, data, message);

    public static ApiResponse<T> CreatedResponse(T data, string? message = null)
        => new(201, data, message ?? "Resource created successfully");

    public static ApiResponse<T> FailureResponse(int statusCode, string message)
        => new(statusCode, default, message);
}

/// <summary>
/// API response for validation errors
/// </summary>
public class ApiValidationErrorResponse : ApiResponse
{
    public IEnumerable<ValidationError> Errors { get; set; }

    public ApiValidationErrorResponse(string? message = null)
        : base(400, message ?? "Validation failed")
    {
        Errors = [];
    }

    public ApiValidationErrorResponse(IEnumerable<ValidationError> errors, string? message = null)
        : base(400, message ?? "Validation failed")
    {
        Errors = errors;
    }
}

/// <summary>
/// Validation error detail
/// </summary>
public class ValidationError
{
    public string Field { get; set; } = string.Empty;
    public string Message { get; set; } = string.Empty;
    public object? AttemptedValue { get; set; }

    public ValidationError() { }

    public ValidationError(string field, string message, object? attemptedValue = null)
    {
        Field = field;
        Message = message;
        AttemptedValue = attemptedValue;
    }
}

/// <summary>
/// API response for exceptions (includes stack trace in development)
/// </summary>
public class ApiExceptionResponse : ApiResponse
{
    public string? Details { get; set; }
    public string? StackTrace { get; set; }
    public string? InnerException { get; set; }

    public ApiExceptionResponse(int statusCode, string? message = null, string? details = null)
        : base(statusCode, message)
    {
        Details = details;
    }
}