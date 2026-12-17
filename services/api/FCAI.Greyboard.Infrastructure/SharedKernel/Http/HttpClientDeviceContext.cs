using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Microsoft.AspNetCore.Http;

namespace Greyboard.Infrastructure.SharedKernel.Http;

public class HttpClientDeviceContext : IClientDeviceContext
{
    public const string DeviceIdHeader = "X-Greyboard-Device-Id";
    public const string DeviceNameHeader = "X-Greyboard-Device-Name";
    public const string ClientPlatformHeader = "X-Greyboard-Client";

    private readonly IHttpContextAccessor _httpContextAccessor;

    public HttpClientDeviceContext(IHttpContextAccessor httpContextAccessor)
    {
        _httpContextAccessor = httpContextAccessor;
    }

    public string? DeviceId => ReadHeader(DeviceIdHeader, 256);

    public string? DeviceName => ReadHeader(DeviceNameHeader, 256);

    public string ClientPlatform => ReadHeader(ClientPlatformHeader, 64) ?? "Web";

    private string? ReadHeader(string headerName, int maxLength)
    {
        var headers = _httpContextAccessor.HttpContext?.Request.Headers;
        if (headers is null || !headers.TryGetValue(headerName, out var values))
            return null;

        var raw = values.FirstOrDefault()?.Trim();
        if (string.IsNullOrWhiteSpace(raw))
            return null;

        return raw.Length <= maxLength ? raw : raw[..maxLength];
    }
}
