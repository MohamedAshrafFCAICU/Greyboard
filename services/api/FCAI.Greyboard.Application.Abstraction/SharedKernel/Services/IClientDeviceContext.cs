namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;

public interface IClientDeviceContext
{
    string? DeviceId { get; }
    string? DeviceName { get; }
    string ClientPlatform { get; }
}
