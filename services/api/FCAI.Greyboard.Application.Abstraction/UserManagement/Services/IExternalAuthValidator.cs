using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;

namespace FCAI.Greyboard.Application.Abstraction.UserManagement.Services;

public class ExternalAuthResult
{
    public bool IsValid { get; set; }
    public string Email { get; set; } = string.Empty;
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? ErrorMessage { get; set; }
}

public interface IExternalAuthValidator
{
    ExternalAuthProvider Provider { get; }
    Task<ExternalAuthResult> ValidateAsync(string token, CancellationToken cancellationToken = default);
}
