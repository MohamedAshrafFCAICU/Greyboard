namespace Greyboard.API.Extensions;


public static class CorsExtensions
{
    public const string DefaultPolicyName = "GreyboardCorsPolicy";
    public const string StrictPolicyName = "GreyboardStrictCorsPolicy";

    public static IServiceCollection AddGreyboardCors(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var corsSettings = configuration.GetSection("CorsSettings").Get<CorsSettings>()
            ?? new CorsSettings();

        services.AddCors(options =>
        {
            options.AddPolicy(DefaultPolicyName, policy =>
            {
                if (corsSettings.AllowedOrigins?.Length > 0)
                {
                    policy.WithOrigins(corsSettings.AllowedOrigins);
                }
                else
                {
                    policy.AllowAnyOrigin();
                }

                policy
                    .WithMethods(corsSettings.AllowedMethods ?? ["GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"])
                    .WithHeaders(corsSettings.AllowedHeaders ?? ["Content-Type", "Authorization", "X-Correlation-ID", "X-Requested-With"])
                    .WithExposedHeaders(corsSettings.ExposedHeaders ?? ["X-Correlation-ID", "X-Pagination", "Content-Disposition"])
                    .SetPreflightMaxAge(TimeSpan.FromSeconds(corsSettings.PreflightMaxAgeSeconds));

                if (corsSettings.AllowCredentials && corsSettings.AllowedOrigins?.Length > 0)
                {
                    policy.AllowCredentials();
                }
            });

            options.AddPolicy(StrictPolicyName, policy =>
            {
                if (corsSettings.StrictOrigins?.Length > 0)
                {
                    policy.WithOrigins(corsSettings.StrictOrigins);
                }
                else if (corsSettings.AllowedOrigins?.Length > 0)
                {
                    policy.WithOrigins(corsSettings.AllowedOrigins);
                }

                policy
                    .WithMethods("GET", "POST")
                    .WithHeaders("Content-Type", "Authorization")
                    .SetPreflightMaxAge(TimeSpan.FromMinutes(10));

                if (corsSettings.AllowCredentials)
                {
                    policy.AllowCredentials();
                }
            });
        });

        return services;
    }

    public static IApplicationBuilder UseGreyboardCors(
        this IApplicationBuilder app,
        string policyName = DefaultPolicyName)
    {
        return app.UseCors(policyName);
    }
}

public class CorsSettings
{
    public string[]? AllowedOrigins { get; set; }
    public string[]? StrictOrigins { get; set; }
    public string[]? AllowedMethods { get; set; }
    public string[]? AllowedHeaders { get; set; }
    public string[]? ExposedHeaders { get; set; }
    public bool AllowCredentials { get; set; } = true;
    public int PreflightMaxAgeSeconds { get; set; } = 600;
}