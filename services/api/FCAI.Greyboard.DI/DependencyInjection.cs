
using Greyboard.DI.Extensions;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace Greyboard.DI;


public static class DependencyInjection
{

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