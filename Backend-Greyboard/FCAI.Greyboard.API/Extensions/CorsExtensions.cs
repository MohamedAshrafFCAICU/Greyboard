// API/Extensions/CorsExtensions.cs
namespace Greyboard.API.Extensions;

/// <summary>
/// CORS configuration extensions
/// </summary>
public static class CorsExtensions
{
    public const string DefaultPolicyName = "GreyboardCorsPolicy";
    public const string StrictPolicyName = "GreyboardStrictCorsPolicy";

    /// <summary>
    /// Adds comprehensive CORS configuration
    /// </summary>
    public static IServiceCollection AddGreyboardCors(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var corsSettings = configuration.GetSection("CorsSettings").Get<CorsSettings>()
            ?? new CorsSettings();

        services.AddCors(options =>
        {
            // Default policy - more permissive for general API access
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

            // Strict policy - for sensitive endpoints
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

    /// <summary>
    /// Uses the Greyboard CORS middleware
    /// </summary>
    public static IApplicationBuilder UseGreyboardCors(
        this IApplicationBuilder app,
        string policyName = DefaultPolicyName)
    {
        return app.UseCors(policyName);
    }
}

/// <summary>
/// CORS settings from configuration
/// </summary>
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