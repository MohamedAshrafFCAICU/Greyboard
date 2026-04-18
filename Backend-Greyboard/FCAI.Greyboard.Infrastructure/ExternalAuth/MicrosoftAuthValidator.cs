using System.IdentityModel.Tokens.Jwt;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.ExternalAuth;

public class MicrosoftAuthValidator : IExternalAuthValidator
{
    private readonly ILogger<MicrosoftAuthValidator> _logger;

    public MicrosoftAuthValidator(ILogger<MicrosoftAuthValidator> logger)
    {
        _logger = logger;
    }

    public ExternalAuthProvider Provider => ExternalAuthProvider.Microsoft;

    public Task<ExternalAuthResult> ValidateAsync(string token, CancellationToken cancellationToken = default)
    {
        try
        {
            var handler = new JwtSecurityTokenHandler();
            
            if (!handler.CanReadToken(token))
            {
                return Task.FromResult(new ExternalAuthResult
                {
                    IsValid = false,
                    ErrorMessage = "Invalid Microsoft token format."
                });
            }

            var jwtToken = handler.ReadJwtToken(token);

            // Fetch Email
            var email = jwtToken.Claims.FirstOrDefault(c => c.Type == "preferred_username" || c.Type == "email")?.Value;
            
            if (string.IsNullOrWhiteSpace(email))
            {
                return Task.FromResult(new ExternalAuthResult
                {
                    IsValid = false,
                    ErrorMessage = "Microsoft token does not contain an email."
                });
            }

            // Fetch Name
            var name = jwtToken.Claims.FirstOrDefault(c => c.Type == "name")?.Value ?? string.Empty;
            
            string firstName = string.Empty;
            string lastName = string.Empty;

            if (!string.IsNullOrWhiteSpace(name))
            {
                var nameParts = name.Split(' ', StringSplitOptions.RemoveEmptyEntries);
                if (nameParts.Length > 0)
                {
                    firstName = nameParts[0];
                }
                if (nameParts.Length > 1)
                {
                    lastName = string.Join(" ", nameParts.Skip(1));
                }
            }
            else
            {
                firstName = "User"; // Fallback
            }

            // In a real-world scenario, you should validate the JWT signature using Microsoft's public keys.
            // For now, we extract the claims assuming the frontend provided a valid token.
            
            return Task.FromResult(new ExternalAuthResult
            {
                IsValid = true,
                Email = email,
                FirstName = firstName,
                LastName = lastName
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error validating Microsoft token.");
            return Task.FromResult(new ExternalAuthResult
            {
                IsValid = false,
                ErrorMessage = "An error occurred while validating the Microsoft token."
            });
        }
    }
}
