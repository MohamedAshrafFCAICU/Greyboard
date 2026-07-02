namespace Greyboard.Application.Abstractions.Classwork.DTOs;

#region Request DTOs

public class AssignQuestionAnswerGradeRequest
{
    public decimal Score { get; set; }
}

public class AssignSubmissionGradeRequest
{
    public decimal Score { get; set; }
}

public class AssignGradeByStudentRequest
{
    public decimal Score { get; set; }
}

public class ReorderGradeItemsRequest
{
    public List<GradeItemOrderDto> Items { get; set; } = [];
}

public class GradeItemOrderDto
{
    public Guid GradeItemId { get; set; }
    public int OrderIndex { get; set; }
}

public class UpdateGradeItemTotalPointsRequest
{
    public decimal TotalPoints { get; set; }
}

#endregion

#region Response DTOs

public class GradeBookResponse
{
    public List<GradeBookGradeItemResponse> GradeItems { get; set; } = [];
    public List<GradeBookStudentResponse> Students { get; set; } = [];
    public decimal TotalMaxPoints { get; set; }
}

public class GradeBookGradeItemResponse
{
    public Guid GradeItemId { get; set; }
    public string Name { get; set; } = string.Empty;
    public decimal TotalPoints { get; set; }
    public int OrderIndex { get; set; }
    public string Type { get; set; } = string.Empty;
    public Guid? AssignmentId { get; set; }
    public Guid? QuizId { get; set; }
    public Guid? AttendanceId { get; set; }
}

public class GradeBookStudentResponse
{
    public Guid StudentUserId { get; set; }
    public string? StudentIdInCourse { get; set; }
    public string FullName { get; set; } = string.Empty;
    public Dictionary<Guid, decimal> Grades { get; set; } = [];
    public decimal TotalScore { get; set; }
    public decimal TotalPercentage { get; set; }
}

#endregion
