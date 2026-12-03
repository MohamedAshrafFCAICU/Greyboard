namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface IMessageBroker
{
    void Connect();
    void Publish<T>(string queueName, T message);
    void Subscribe<T>(string queueName, Action<T> handler);
}
