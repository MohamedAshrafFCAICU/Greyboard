using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.BackgroundServices;

public class ConsumerHostedService : IHostedService
{
    private readonly IEnumerable<IConsumer> _consumers;
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<ConsumerHostedService> _logger;

    public ConsumerHostedService(
        IEnumerable<IConsumer> consumers,
        MessageBrokerSettings settings,
        ILogger<ConsumerHostedService> logger)
    {
        _consumers = consumers;
        _settings = settings;
        _logger = logger;
    }

    public Task StartAsync(CancellationToken cancellationToken)
    {
        if (!_settings.Enabled)
        {
            _logger.LogInformation("Message broker is disabled (MessageBrokerSettings:Enabled = false). Skipping RabbitMQ consumers.");
            return Task.CompletedTask;
        }

        _logger.LogInformation("Starting message consumers...");

        foreach (var consumer in _consumers)
        {
            try
            {
                consumer.StartListening();
                _logger.LogInformation("Started consumer: {ConsumerType}", consumer.GetType().Name);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to start consumer: {ConsumerType}", consumer.GetType().Name);
            }
        }

        _logger.LogInformation("All consumers started successfully");
        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken)
    {
        if (!_settings.Enabled)
        {
            return Task.CompletedTask;
        }

        _logger.LogInformation("Stopping message consumers...");

        foreach (var consumer in _consumers)
        {
            try
            {
                consumer.StopListening();
                _logger.LogInformation("Stopped consumer: {ConsumerType}", consumer.GetType().Name);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to stop consumer: {ConsumerType}", consumer.GetType().Name);
            }
        }

        _logger.LogInformation("All consumers stopped");
        return Task.CompletedTask;
    }
}
