// DI/Extensions/InfrastructureServiceExtensions.cs
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Infrastructure.SharedKernel.Attachments;
using Greyboard.Infrastructure.SharedKernel.Email;
using Greyboard.Infrastructure.SharedKernel.FileStorage;
using Greyboard.Infrastructure.SharedKernel.Logging;
using Greyboard.Infrastructure.ExternalAuth;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace Greyboard.DI.Extensions;

/// <summary>
/// Infrastructure layer service registration
/// </summary>
public static class InfrastructureServiceExtensions
{
    public static IServiceCollection AddInfrastructureServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        // Configure settings
        services.Configure<EmailSettings>(configuration.GetSection("EmailSettings"));
        services.Configure<FileStorageSettings>(configuration.GetSection("FileStorageSettings"));

        // Register services
        services.AddScoped<ILoggingService, LoggingService>();
        services.AddScoped<IEmailService, EmailService>();
        services.AddScoped<IFileStorageService, LocalFileStorageService>();
        services.AddScoped<IAttachmentService, AttachmentService>();
        services.AddScoped<IFileUploadResolver, FileUploadResolver>();
        services.AddScoped<IExternalAuthValidator, MicrosoftAuthValidator>();
        services.AddScoped<IExternalAuthValidator, GoogleAuthValidator>();

        // Add HttpContextAccessor
        services.AddHttpContextAccessor();

        return services;
    }
}