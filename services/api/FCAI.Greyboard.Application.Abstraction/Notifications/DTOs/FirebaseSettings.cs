namespace Greyboard.Application.Abstractions.Notifications.DTOs;

public class FirebaseSettings
{
    public bool Enabled { get; set; } = false;
    public string? ProjectId { get; set; }
    public string? ServiceAccountJsonPath { get; set; }
    public string? ServiceAccountJson { get; set; }
    public string AndroidChannelId { get; set; } = "greyboard_notifications";
}
