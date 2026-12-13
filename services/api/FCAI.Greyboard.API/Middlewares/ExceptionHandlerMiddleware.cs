using System.ComponentModel.DataAnnotations;
using System.Diagnostics;
using System.Net;
using System.Text.Json;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using ValidationException = Greyboard.Application.SharedKernel.Exceptions.ValidationException;

namespace Greyboard.API.Middlewares;

public class ExceptionHandlerMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionHandlerMiddleware> _logger;
    private readonly IWebHostEnvironment _env;

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        WriteIndented = false
    };

    public ExceptionHandlerMiddleware(
        RequestDelegate next,
        ILogger<ExceptionHandlerMiddleware> logger,
        IWebHostEnvironment env)
    {
        _next = next;
        _logger = logger;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext httpContext, ILoggingService loggingService)
    {
        try
        {
            await _next(httpContext);
        }
        catch (Exception ex)
        {
            await HandleExceptionAsync(httpContext, ex, loggingService);
        }
    }

    private async Task HandleExceptionAsync(HttpContext httpContext, Exception exception, ILoggingService loggingService)
    {
        var traceId = Activity.Current?.Id ?? httpContext.TraceIdentifier;
        var (statusCode, response) = CreateErrorResponse(exception, traceId);

        LogException(exception, httpContext, traceId, statusCode, loggingService);

        httpContext.Response.StatusCode = statusCode;
        httpContext.Response.ContentType = "application/json";

        if (exception is TooManyRequestsException rateLimitEx && rateLimitEx.RetryAfterSeconds.HasValue)
        {
            httpContext.Response.Headers["Retry-After"] = rateLimitEx.RetryAfterSeconds.Value.ToString();
        }

        if (!httpContext.Response.HasStarted)
        {
            await httpContext.Response.WriteAsync(JsonSerializer.Serialize(response, JsonOptions));
        }
    }

    private (int StatusCode, ApiResponse Response) CreateErrorResponse(Exception exception, string traceId)
    {
        return exception switch
        {
            ValidationException validationEx => (
                (int)HttpStatusCode.BadRequest,
                new ApiValidationErrorResponse(validationEx.Errors, validationEx.Message)
                {
                    TraceId = traceId
                }
            ),

            NotFoundException notFoundEx => (
                (int)HttpStatusCode.NotFound,
                new ApiResponse((int)HttpStatusCode.NotFound, notFoundEx.Message)
                {
                    TraceId = traceId
                }
            ),

            BadRequestException badRequestEx => (
                (int)HttpStatusCode.BadRequest,
                CreateExceptionResponse(HttpStatusCode.BadRequest, badRequestEx, traceId)
            ),

            UnauthorizedException unauthorizedEx => (
                (int)HttpStatusCode.Unauthorized,
                CreateExceptionResponse(HttpStatusCode.Unauthorized, unauthorizedEx, traceId)
            ),

            ForbiddenException forbiddenEx => (
                (int)HttpStatusCode.Forbidden,
                CreateExceptionResponse(HttpStatusCode.Forbidden, forbiddenEx, traceId)
            ),

            ConflictException conflictEx => (
                (int)HttpStatusCode.Conflict,
                CreateExceptionResponse(HttpStatusCode.Conflict, conflictEx, traceId)
            ),

            TooManyRequestsException rateLimitEx => (
                (int)HttpStatusCode.TooManyRequests,
                CreateExceptionResponse(HttpStatusCode.TooManyRequests, rateLimitEx, traceId)
            ),

            BusinessRuleException businessEx => (
                (int)HttpStatusCode.UnprocessableEntity,
                CreateExceptionResponse(HttpStatusCode.UnprocessableEntity, businessEx, traceId)
            ),

            ExternalServiceException externalEx => (
                (int)HttpStatusCode.BadGateway,
                CreateExceptionResponse(HttpStatusCode.BadGateway, externalEx, traceId)
            ),

            FileOperationException fileEx => (
                (int)HttpStatusCode.BadRequest,
                CreateExceptionResponse(HttpStatusCode.BadRequest, fileEx, traceId)
            ),

            OperationCanceledException => (
                499,
                new ApiResponse(499, "The request was cancelled.")
                {
                    TraceId = traceId
                }
            ),

            TimeoutException => (
                (int)HttpStatusCode.GatewayTimeout,
                new ApiResponse((int)HttpStatusCode.GatewayTimeout, "The request timed out.")
                {
                    TraceId = traceId
                }
            ),

            ArgumentNullException argNullEx => (
                (int)HttpStatusCode.BadRequest,
                new ApiResponse((int)HttpStatusCode.BadRequest,
                    _env.IsDevelopment() ? argNullEx.Message : "A required parameter was missing.")
                {
                    TraceId = traceId
                }
            ),

            ArgumentException argEx => (
                (int)HttpStatusCode.BadRequest,
                new ApiResponse((int)HttpStatusCode.BadRequest,
                    _env.IsDevelopment() ? argEx.Message : "Invalid argument provided.")
                {
                    TraceId = traceId
                }
            ),

            InvalidOperationException invalidOpEx => (
                (int)HttpStatusCode.BadRequest,
                new ApiResponse((int)HttpStatusCode.BadRequest,
                    _env.IsDevelopment() ? invalidOpEx.Message : "Invalid operation.")
                {
                    TraceId = traceId
                }
            ),

            NotImplementedException => (
                (int)HttpStatusCode.NotImplemented,
                new ApiResponse((int)HttpStatusCode.NotImplemented, "This feature is not yet implemented.")
                {
                    TraceId = traceId
                }
            ),

            _ => (
                (int)HttpStatusCode.InternalServerError,
                CreateInternalErrorResponse(exception, traceId)
            )
        };
    }

    private ApiExceptionResponse CreateExceptionResponse(HttpStatusCode statusCode,
        ApplicationExceptionBase exception, string traceId)
    {
        var response = new ApiExceptionResponse((int)statusCode, exception.Message)
        {
            TraceId = traceId
        };

        if (_env.IsDevelopment())
        {
            response.Details = exception.ErrorCode;
            response.StackTrace = exception.StackTrace;
            response.InnerException = exception.InnerException?.Message;
        }

        return response;
    }

    private ApiExceptionResponse CreateInternalErrorResponse(Exception exception, string traceId)
    {
        if (_env.IsDevelopment())
        {
            return new ApiExceptionResponse(
                (int)HttpStatusCode.InternalServerError,
                exception.Message,
                exception.StackTrace)
            {
                TraceId = traceId,
                InnerException = GetInnerExceptionMessages(exception)
            };
        }

        return new ApiExceptionResponse(
            (int)HttpStatusCode.InternalServerError,
            "An unexpected error occurred. Please try again later.")
        {
            TraceId = traceId
        };
    }

    private static string? GetInnerExceptionMessages(Exception exception)
    {
        var messages = new List<string>();
        var current = exception.InnerException;

        while (current != null)
        {
            messages.Add(current.Message);
            current = current.InnerException;
        }

        return messages.Count > 0 ? string.Join(" -> ", messages) : null;
    }

    private void LogException(Exception exception, HttpContext httpContext, string traceId, int statusCode, ILoggingService loggingService)
    {
        var logLevel = statusCode >= 500 ? Microsoft.Extensions.Logging.LogLevel.Error : Microsoft.Extensions.Logging.LogLevel.Warning;
        var userId = httpContext.User?.FindFirst("uid")?.Value ?? "Anonymous";
        var requestPath = httpContext.Request.Path;
        var requestMethod = httpContext.Request.Method;

        var logMessage = "Exception occurred - TraceId: {TraceId}, StatusCode: {StatusCode}, " +
                        "UserId: {UserId}, Method: {Method}, Path: {Path}, " +
                        "ExceptionType: {ExceptionType}, Message: {Message}";

        if (statusCode >= 500)
        {
            _logger.LogError(exception, logMessage,
                traceId, statusCode, userId, requestMethod, requestPath,
                exception.GetType().Name, exception.Message);

            loggingService.LogError(exception, "Unhandled exception occurred",
                traceId, statusCode, userId, requestMethod, requestPath);
        }
        else
        {
            _logger.LogWarning(logMessage,
                traceId, statusCode, userId, requestMethod, requestPath,
                exception.GetType().Name, exception.Message);
        }

        if (exception is UnauthorizedException or ForbiddenException)
        {
            loggingService.LogSecurity(
                exception is UnauthorizedException ? "AuthenticationFailure" : "AuthorizationFailure",
                userId,
                httpContext.Connection.RemoteIpAddress?.ToString() ?? "Unknown",
                false,
                exception.Message);
        }
    }
}