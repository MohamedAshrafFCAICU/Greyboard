using Greyboard.Infrastructure.SharedIntegration.Messages;

namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface IPlagiarismCheckDispatcher
{
    Task<bool> DispatchAsync(PlagiarismCheckMessage message, CancellationToken cancellationToken = default);
}
