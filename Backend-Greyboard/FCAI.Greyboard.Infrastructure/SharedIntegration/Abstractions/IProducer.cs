namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface IProducer<TMessage>
{
    void Send(TMessage message);
}
