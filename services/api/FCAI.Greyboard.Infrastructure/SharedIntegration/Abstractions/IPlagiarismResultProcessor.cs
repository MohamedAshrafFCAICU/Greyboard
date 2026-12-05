using Greyboard.Infrastructure.SharedIntegration.Messages;

namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface IPlagiarismResultProcessor
{
    Task<bool> ProcessAsync(PlagiarismResultMessage message, CancellationToken cancellationToken = default);
}
