// DI/DependencyInjection.cs
using Greyboard.DI.Extensions;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace Greyboard.DI;

/// <summary>
/// Main entry point for dependency injection configuration
/// </summary>
public static class DependencyInjection
{
    /// <summary>
    /// Adds all Greyboard services to the service collection
    /// </summary>
    public static IServiceCollection AddGreyboardServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services
            .AddApplicationServices(configuration)
            .AddInfrastructureServices(configuration)
            .AddPersistenceServices(configuration)
            .AddAuthenticationServices(configuration);

        return services;
    }
}