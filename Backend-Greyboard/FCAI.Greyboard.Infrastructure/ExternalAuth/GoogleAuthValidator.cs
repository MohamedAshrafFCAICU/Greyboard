using System.IdentityModel.Tokens.Jwt;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.ExternalAuth;

public class GoogleAuthValidator : IExternalAuthValidator
{
    private readonly ILogger<GoogleAuthValidator> _logger;

    public GoogleAuthValidator(ILogger<GoogleAuthValidator> logger)
    {
        _logger = logger;
    }

    public ExternalAuthProvider Provider => ExternalAuthProvider.Google;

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
                    ErrorMessage = "Invalid Google token format."
                });
            }

            var jwtToken = handler.ReadJwtToken(token);

            var email = jwtToken.Claims.FirstOrDefault(c => c.Type == "email")?.Value;
            
            if (string.IsNullOrWhiteSpace(email))
            {
                return Task.FromResult(new ExternalAuthResult
                {
                    IsValid = false,
                    ErrorMessage = "Google token does not contain an email."
                });
            }

            string firstName = jwtToken.Claims.FirstOrDefault(c => c.Type == "given_name")?.Value ?? "Google";
            string lastName = jwtToken.Claims.FirstOrDefault(c => c.Type == "family_name")?.Value ?? "User";


            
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
            _logger.LogError(ex, "Error validating Google token.");
            return Task.FromResult(new ExternalAuthResult
            {
                IsValid = false,
                ErrorMessage = "An error occurred while validating the Google token."
            });
        }
    }
}
