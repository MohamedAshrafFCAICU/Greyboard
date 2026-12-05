using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Consumers;

public class PlagiarismResultConsumer : IConsumer
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly IPlagiarismResultProcessor _resultProcessor;
    private readonly ILogger<PlagiarismResultConsumer> _logger;
    private bool _isListening;

    public PlagiarismResultConsumer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        IPlagiarismResultProcessor resultProcessor,
        ILogger<PlagiarismResultConsumer> logger)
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

        _logger.LogInformation("Starting plagiarism result consumer");
        _messageBroker.Subscribe<PlagiarismResultMessage>(_settings.PlagiarismResultQueueName, HandleMessage);
        _isListening = true;
    }

    public void StopListening()
    {
        _isListening = false;
        _logger.LogInformation("Stopped plagiarism result consumer");
    }

    private void HandleMessage(PlagiarismResultMessage message)
    {
        try
        {
            _resultProcessor.ProcessAsync(message, CancellationToken.None).GetAwaiter().GetResult();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error processing plagiarism results for assignment {AssignmentId}", message.AssignmentId);
        }
    }
}
