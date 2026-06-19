using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Producers;

public class PlagiarismCheckProducer : IProducer<PlagiarismCheckMessage>
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<PlagiarismCheckProducer> _logger;

    public PlagiarismCheckProducer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        ILogger<PlagiarismCheckProducer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
        _logger = logger;
    }

    public void Send(PlagiarismCheckMessage message)
    {
        _logger.LogInformation(
            "Sending plagiarism check request for assignment {AssignmentId} with {Count} submissions",
            message.AssignmentId,
            message.SubmissionObjects.Count);

        _messageBroker.Publish(_settings.PlagiarismCheckQueueName, message);
    }
}
