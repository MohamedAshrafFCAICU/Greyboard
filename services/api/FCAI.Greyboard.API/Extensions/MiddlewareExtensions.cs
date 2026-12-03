using Greyboard.API.Middlewares;

namespace Greyboard.API.Extensions;


public static class MiddlewareExtensions
{
   
    public static IApplicationBuilder UseGreyboardMiddleware(this IApplicationBuilder app)
    {
        app.UseMiddleware<CorrelationIdMiddleware>();

        app.UseMiddleware<ExceptionHandlerMiddleware>();

        app.UseMiddleware<RequestLoggingMiddleware>();

        return app;
    }
}