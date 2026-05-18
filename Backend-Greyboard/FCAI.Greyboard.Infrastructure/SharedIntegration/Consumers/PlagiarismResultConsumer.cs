using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Consumers;

public class PlagiarismResultConsumer : IConsumer
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<PlagiarismResultConsumer> _logger;
    private bool _isListening;

    public PlagiarismResultConsumer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        ILogger<PlagiarismResultConsumer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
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
        _logger.LogInformation(
            "Received plagiarism result for submission {SubmissionId} with risk score {RiskScore}",
            message.AssignmentSubmissionId,
            message.RiskScore);
    }
}
