namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class RespondToEnrollmentsBulkRequest
{
    public List<Guid> EnrollmentUserIds { get; set; } = [];
    public EnrollmentResponse Response { get; set; }
}

public class RespondToEnrollmentsBulkResponse
{
    public int TotalProcessed { get; set; }
    public int AcceptedCount { get; set; }
    public int RejectedCount { get; set; }
    public int RejectedDueToCapacityCount { get; set; }
}
