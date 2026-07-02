// DI/Extensions/AuthenticationServiceExtensions.cs
using System.Text;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Domain.Entities.UserManagement.Enums;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Tokens;

namespace Greyboard.DI.Extensions;

/// <summary>
/// Authentication and authorization service registration (JWT Bearer + SSO providers)
/// </summary>
public static class AuthenticationServiceExtensions
{
    public static IServiceCollection AddAuthenticationServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        var jwtSettings = configuration.GetSection("JwtSettings");

        var secretKey = jwtSettings["SecretKey"]
            ?? throw new InvalidOperationException("JWT SecretKey is not configured.");

        var issuer = jwtSettings["Issuer"]
            ?? throw new InvalidOperationException("JWT Issuer is not configured.");

        var audience = jwtSettings["Audience"]
            ?? throw new InvalidOperationException("JWT Audience is not configured.");

        services.AddAuthentication(options =>
        {
            options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
            options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
            options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
        })
        .AddJwtBearer(options =>
        {
            options.SaveToken = true;
            options.RequireHttpsMetadata = false; // Set to true in production
            options.TokenValidationParameters = new TokenValidationParameters
            {
                ValidateIssuer = true,
                ValidateAudience = true,
                ValidateLifetime = true,
                ValidateIssuerSigningKey = true,
                ValidIssuer = issuer,
                ValidAudience = audience,
                IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(secretKey)),
                ClockSkew = TimeSpan.Zero // No tolerance for token expiry
            };
            options.Events = new JwtBearerEvents
            {
                OnTokenValidated = async context =>
                {
                    var principal = context.Principal;
                    var userIdValue = principal?.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value;
                    var sessionIdValue = principal?.FindFirst(SystemConstants.ClaimTypes.SessionId)?.Value;

                    if (!Guid.TryParse(userIdValue, out var userId) ||
                        !Guid.TryParse(sessionIdValue, out var sessionId))
                    {
                        context.Fail("Token is missing required session claims.");
                        return;
                    }

                    var dbContext = context.HttpContext.RequestServices.GetRequiredService<ApplicationDbContext>();
                    var now = DateTime.UtcNow;
                    var nowOffset = DateTimeOffset.UtcNow;

                    var sessionIsActive = await dbContext.UserSessions.AnyAsync(s =>
                        s.Id == sessionId &&
                        s.UserId == userId &&
                        s.SessionStatus == SessionStatus.Active &&
                        s.ExpiresAt > now,
                        context.HttpContext.RequestAborted);

                    if (!sessionIsActive)
                    {
                        context.Fail("Session is no longer active.");
                        return;
                    }

                    var accountIsActive = await dbContext.Users.AnyAsync(u =>
                        u.Id == userId &&
                        (!u.LockoutEnd.HasValue || u.LockoutEnd <= nowOffset),
                        context.HttpContext.RequestAborted);

                    if (!accountIsActive)
                    {
                        context.Fail("Account is locked or inactive.");
                    }
                }
            };
        });

        // Google SSO — configure when client credentials are available
        // .AddGoogle(options =>
        // {
        //     options.ClientId = configuration["Authentication:Google:ClientId"]!;
        //     options.ClientSecret = configuration["Authentication:Google:ClientSecret"]!;
        // })

        // Microsoft SSO — configure when client credentials are available
        // .AddMicrosoftAccount(options =>
        // {
        //     options.ClientId = configuration["Authentication:Microsoft:ClientId"]!;
        //     options.ClientSecret = configuration["Authentication:Microsoft:ClientSecret"]!;
        // });

        services.AddAuthorization();

        return services;
    }
}
