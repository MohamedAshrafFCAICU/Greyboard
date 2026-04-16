// API/Extensions/MiddlewareExtensions.cs
using Greyboard.API.Middlewares;

namespace Greyboard.API.Extensions;

/// <summary>
/// Middleware pipeline extensions
/// </summary>
public static class MiddlewareExtensions
{
    /// <summary>
    /// Adds all Greyboard middleware to the pipeline
    /// </summary>
    public static IApplicationBuilder UseGreyboardMiddleware(this IApplicationBuilder app)
    {
        // Correlation ID should be first to ensure all subsequent middleware has access
        app.UseMiddleware<CorrelationIdMiddleware>();

        // Exception handler should wrap all other middleware
        app.UseMiddleware<ExceptionHandlerMiddleware>();

        // Request logging
        app.UseMiddleware<RequestLoggingMiddleware>();

        return app;
    }
}