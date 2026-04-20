namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ConfirmEmailChangeRequest
{
    public string Code { get; init; } = string.Empty;
}
