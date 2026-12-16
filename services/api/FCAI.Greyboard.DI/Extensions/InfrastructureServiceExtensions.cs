
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Infrastructure.ExternalAuth;
using Greyboard.Infrastructure.LiveSessions;
using Greyboard.Infrastructure.Notifications;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Consumers;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Producers;
using Greyboard.Infrastructure.SharedIntegration.RabbitMQ;
using Greyboard.Infrastructure.SharedIntegration.Services;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Greyboard.Infrastructure.SharedKernel.Attachments;
using Greyboard.Infrastructure.SharedKernel.Email;
using Greyboard.Infrastructure.SharedKernel.FileStorage;
using Greyboard.Infrastructure.SharedKernel.Http;
using Greyboard.Infrastructure.SharedKernel.Logging;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace Greyboard.DI.Extensions;


public static class InfrastructureServiceExtensions
{
    public static IServiceCollection AddInfrastructureServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.Configure<EmailSettings>(configuration.GetSection("EmailSettings"));
        services.Configure<FileStorageSettings>(configuration.GetSection("FileStorageSettings"));
        services.Configure<ViolationCaptureSettings>(configuration.GetSection("ViolationCaptureSettings"));
        services.Configure<MeetingSettings>(configuration.GetSection("MeetingSettings"));
        services.Configure<FirebaseSettings>(configuration.GetSection("FirebaseSettings"));

        services.AddHttpClient("FcmHttpClient", client =>
        {
            client.Timeout = TimeSpan.FromSeconds(15);
        });
        services.AddSingleton<IPushNotificationService, FcmPushNotificationService>();

        var messageBrokerSettings = configuration.GetSection("MessageBrokerSettings").Get<MessageBrokerSettings>() ?? new MessageBrokerSettings();
        services.AddSingleton(messageBrokerSettings);

        var plagiarismServiceSettings = configuration.GetSection("PlagiarismServiceSettings").Get<PlagiarismServiceSettings>() ?? new PlagiarismServiceSettings();
        services.AddSingleton(plagiarismServiceSettings);

        var cheatingDetectionServiceSettings = configuration.GetSection("CheatingDetectionServiceSettings").Get<CheatingDetectionServiceSettings>() ?? new CheatingDetectionServiceSettings();
        services.AddSingleton(cheatingDetectionServiceSettings);

        services.AddScoped<ILoggingService, LoggingService>();
        services.AddScoped<IEmailService, EmailService>();
        services.AddScoped<IFileStorageService, LocalFileStorageService>();
        services.AddScoped<IAttachmentService, AttachmentService>();
        services.AddScoped<IFileUploadResolver, FileUploadResolver>();
        services.AddScoped<IExternalAuthValidator, MicrosoftAuthValidator>();
        services.AddScoped<IExternalAuthValidator, GoogleAuthValidator>();
        services.AddScoped<ICheatingDetectionPublisher, CheatingDetectionPublisher>();
        services.AddScoped<IJitsiTokenProvider, JitsiTokenProvider>();
        services.AddScoped<IClientDeviceContext, HttpClientDeviceContext>();

        services.AddSingleton<IMessageBroker, RabbitMQMessageBroker>();
        services.AddSingleton<IPlagiarismResultProcessor, PlagiarismResultProcessor>();
        services.AddSingleton<IPlagiarismCheckDispatcher, PlagiarismCheckDispatcher>();
        services.AddSingleton<ICheatingDetectionResultProcessor, CheatingDetectionResultProcessor>();
        services.AddSingleton<CheatingDetectionDispatchQueue>();
        services.AddSingleton<IProducer<PlagiarismCheckMessage>, PlagiarismCheckProducer>();
        services.AddSingleton<IProducer<CheatingDetectionMessage>, CheatingDetectionProducer>();
        services.AddSingleton<IConsumer, PlagiarismResultConsumer>();
        services.AddSingleton<IConsumer, CheatingDetectionResultConsumer>();

        services.AddHostedService<Greyboard.Infrastructure.SharedIntegration.BackgroundServices.QuizLifecycleService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.AssignmentStatusBackgroundService>();
        services.AddHostedService<Greyboard.Infrastructure.SharedIntegration.BackgroundServices.ConsumerHostedService>();
        services.AddHostedService<Greyboard.Infrastructure.SharedIntegration.BackgroundServices.CheatingDetectionDispatchBackgroundService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.NotificationBackgroundService>();
        services.AddHostedService<Greyboard.Infrastructure.BackgroundJobs.CourseArchivingBackgroundService>();

        services.AddHttpContextAccessor();

        return services;
    }
}