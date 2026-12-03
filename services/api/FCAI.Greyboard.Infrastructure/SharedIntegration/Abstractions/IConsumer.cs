namespace Greyboard.Infrastructure.SharedIntegration.Abstractions;

public interface IConsumer
{
    void StartListening();
    void StopListening();
}
