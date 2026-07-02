// DI/Extensions/InfrastructureServiceExtensions.cs
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Infrastructure.ExternalAuth;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Consumers;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Producers;
using Greyboard.Infrastructure.SharedIntegration.RabbitMQ;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Greyboard.Infrastructure.SharedKernel.Attachments;
using Greyboard.Infrastructure.SharedKernel.Email;
using Greyboard.Infrastructure.SharedKernel.FileStorage;
using Greyboard.Infrastructure.SharedKernel.Logging;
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

        var messageBrokerSettings = configuration.GetSection("MessageBrokerSettings").Get<MessageBrokerSettings>() ?? new MessageBrokerSettings();
        services.AddSingleton(messageBrokerSettings);

        // Register services
        services.AddScoped<ILoggingService, LoggingService>();
        services.AddScoped<IEmailService, EmailService>();
        services.AddScoped<IFileStorageService, LocalFileStorageService>();
        services.AddScoped<IAttachmentService, AttachmentService>();
        services.AddScoped<IFileUploadResolver, FileUploadResolver>();
        services.AddScoped<IExternalAuthValidator, MicrosoftAuthValidator>();
        services.AddScoped<IExternalAuthValidator, GoogleAuthValidator>();
        services.AddScoped<ICheatingDetectionPublisher, Greyboard.Infrastructure.SharedIntegration.Services.CheatingDetectionPublisher>();

        services.AddSingleton<IMessageBroker, RabbitMQMessageBroker>();
        services.AddSingleton<IProducer<PlagiarismCheckMessage>, PlagiarismCheckProducer>();
        services.AddSingleton<IProducer<CheatingDetectionMessage>, CheatingDetectionProducer>();
        services.AddSingleton<IConsumer, PlagiarismResultConsumer>();
        services.AddSingleton<IConsumer, CheatingDetectionResultConsumer>();

        // Background services
        services.AddHostedService<Greyboard.Infrastructure.SharedIntegration.BackgroundServices.QuizLifecycleService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.AssignmentStatusBackgroundService>();
        services.AddHostedService<Greyboard.Infrastructure.SharedIntegration.BackgroundServices.ConsumerHostedService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.NotificationBackgroundService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.CourseArchivingBackgroundService>();

        // Add HttpContextAccessor
        services.AddHttpContextAccessor();

        return services;
    }
}