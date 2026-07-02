namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class WaitingListItemResponse
{
    public Guid UserId { get; set; }
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? ProfilePicUrl { get; set; }
    public string? StudentIdInCourse { get; set; }
    public DateTime RequestedAt { get; set; }
}

public class GetWaitingListResponse
{
    public List<WaitingListItemResponse> PendingRequests { get; set; } = [];
}
