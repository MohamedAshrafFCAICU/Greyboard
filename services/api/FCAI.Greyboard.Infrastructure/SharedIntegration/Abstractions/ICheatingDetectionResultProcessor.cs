using Greyboard.Infrastructure.SharedIntegration.Messages;

namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface ICheatingDetectionResultProcessor
{
    Task<bool> ProcessAsync(CheatingDetectionResultMessage message, CancellationToken cancellationToken = default);
}
