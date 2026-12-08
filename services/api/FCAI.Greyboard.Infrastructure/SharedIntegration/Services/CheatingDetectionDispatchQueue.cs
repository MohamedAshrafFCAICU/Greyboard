using System.Threading.Channels;
using Greyboard.Infrastructure.SharedIntegration.Messages;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class CheatingDetectionDispatchQueue
{
    private readonly Channel<CheatingDetectionMessage> _channel = Channel.CreateUnbounded<CheatingDetectionMessage>(
        new UnboundedChannelOptions
        {
            SingleReader = true,
            SingleWriter = false
        });

    public ValueTask EnqueueAsync(CheatingDetectionMessage message, CancellationToken cancellationToken = default) =>
        _channel.Writer.WriteAsync(message, cancellationToken);

    public IAsyncEnumerable<CheatingDetectionMessage> ReadAllAsync(CancellationToken cancellationToken) =>
        _channel.Reader.ReadAllAsync(cancellationToken);
}
