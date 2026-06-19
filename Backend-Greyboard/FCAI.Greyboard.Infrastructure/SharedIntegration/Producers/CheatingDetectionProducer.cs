using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Producers;

public class CheatingDetectionProducer : IProducer<CheatingDetectionMessage>
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<CheatingDetectionProducer> _logger;

    public CheatingDetectionProducer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        ILogger<CheatingDetectionProducer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
        _logger = logger;
    }

    public void Send(CheatingDetectionMessage message)
    {
        _logger.LogInformation(
            "Sending cheating detection request for quiz submission {SubmissionId}",
            message.QuizSubmissionId);

        _messageBroker.Publish(_settings.CheatingDetectionQueueName, message);
    }
}
