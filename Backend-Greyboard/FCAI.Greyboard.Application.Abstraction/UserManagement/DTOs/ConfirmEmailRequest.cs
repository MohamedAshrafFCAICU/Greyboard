namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ConfirmEmailRequest
{
    public string Code { get; init; } = string.Empty;
}
