using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Consumers;

public class CheatingDetectionResultConsumer : IConsumer
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly ICheatingDetectionResultProcessor _resultProcessor;
    private readonly ILogger<CheatingDetectionResultConsumer> _logger;
    private bool _isListening;

    public CheatingDetectionResultConsumer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        ICheatingDetectionResultProcessor resultProcessor,
        ILogger<CheatingDetectionResultConsumer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
        _resultProcessor = resultProcessor;
        _logger = logger;
    }

    public void StartListening()
    {
        if (_isListening)
            return;

        _logger.LogInformation("Starting cheating detection result consumer");
        _messageBroker.Subscribe<CheatingDetectionResultMessage>(_settings.CheatingDetectionResultQueueName, HandleMessage);
        _isListening = true;
    }

    public void StopListening()
    {
        _isListening = false;
        _logger.LogInformation("Stopped cheating detection result consumer");
    }

    private void HandleMessage(CheatingDetectionResultMessage message)
    {
        try
        {
            _resultProcessor.ProcessAsync(message, CancellationToken.None).GetAwaiter().GetResult();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to process cheating detection result for submission {SubmissionId}", message.QuizSubmissionId);
        }
    }
}
