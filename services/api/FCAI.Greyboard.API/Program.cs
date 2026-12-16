using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FluentValidation.AspNetCore;
using Greyboard.API.Extensions;
using Greyboard.API.Filters;
using Greyboard.DI;
using Greyboard.DI.Extensions;
using Greyboard.Infrastructure.SharedKernel.Email;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

Log.Logger = new LoggerConfiguration()
    .ReadFrom.Configuration(builder.Configuration)
    .Enrich.FromLogContext()
    .Enrich.WithProperty("MachineName", Environment.MachineName)
    .WriteTo.Console()
    .WriteTo.File(
        path: "logs/greyboard-.log",
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 30,
        outputTemplate: "{Timestamp:yyyy-MM-dd HH:mm:ss.fff zzz} [{Level:u3}] {Message:lj}{NewLine}{Exception}")
    .CreateLogger();

builder.Host.UseSerilog();

try
{
    Log.Information("Starting Greyboard LMS API");

    builder.Services.AddGreyboardServices(builder.Configuration);
    if (builder.Environment.IsDevelopment())
    {
        // Emit OTPs and verification links to dev logs without modifying production EmailService/DI
        builder.Services.AddScoped<EmailService>();
        builder.Services.Replace(ServiceDescriptor.Scoped<IEmailService>(sp =>
            new DevEmailLoggingDecorator(
                sp.GetRequiredService<EmailService>(),
                sp.GetRequiredService<ILogger<DevEmailLoggingDecorator>>())));
    }
    builder.Services.AddGreyboardCors(builder.Configuration);

    builder.Services.AddScoped<CourseDeviceRestrictionFilter>();
    builder.Services.AddControllers(options =>
    {
        options.Filters.AddService<CourseDeviceRestrictionFilter>();
    });
    
    builder.Services.AddFluentValidationAutoValidation();
    
    builder.Services.AddEndpointsApiExplorer();
    builder.Services.AddSwaggerGen(options =>
    {
        options.SwaggerDoc("v1", new() { Title = "Greyboard LMS API", Version = "v1" });
    });

    var app = builder.Build();

    await PersistenceServiceExtensions.ApplyMigrationsAndSeedDatabaseAsync(app.Services);

    await PersistenceServiceExtensions.SeedRolesAsync(app.Services);

    if (app.Environment.IsDevelopment())
    {
        app.UseSwagger();
        app.UseSwaggerUI();
    }

    app.UseGreyboardMiddleware();
    app.UseGreyboardCors();

    app.UseDefaultFiles();
    app.UseStaticFiles();
    app.UseHttpsRedirection();
    app.UseAuthentication();
    app.UseAuthorization();

    app.MapGet("/health", () => Results.Ok(new
    {
        status = "Healthy",
        service = "Greyboard LMS API",
        environment = app.Environment.EnvironmentName,
        timestamp = DateTime.UtcNow
    }));

    app.MapControllers();

    app.MapFallback(context =>
    {
        if (context.Request.Path.StartsWithSegments("/api") ||
            context.Request.Path.StartsWithSegments("/uploads"))
        {
            context.Response.StatusCode = StatusCodes.Status404NotFound;
            return Task.CompletedTask;
        }

        var webRoot = app.Environment.WebRootPath
            ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot");
        var indexPath = Path.Combine(webRoot, "index.html");

        if (!File.Exists(indexPath))
        {
            context.Response.StatusCode = StatusCodes.Status404NotFound;
            return Task.CompletedTask;
        }

        context.Response.ContentType = "text/html; charset=utf-8";
        return context.Response.SendFileAsync(indexPath);
    });

    app.Run();
}
catch (Exception ex)
{
    Log.Fatal(ex, "Application terminated unexpectedly");
}
finally
{
    Log.CloseAndFlush();
}