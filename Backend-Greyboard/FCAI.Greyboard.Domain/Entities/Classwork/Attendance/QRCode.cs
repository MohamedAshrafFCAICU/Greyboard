using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Attendance;

public class QRCode : Entity<Guid>
{
    protected QRCode() { }

    public static QRCode Create(
        Guid attendanceId,
        Guid generatedByUserId,
        string generatedCode,
        int durationBeforeExpiration,
        int? expectedNumberOfStudents = null)
    {
        return new QRCode
        {
            Id = Guid.NewGuid(),
            AttendanceId = attendanceId,
            GeneratedByUserId = generatedByUserId,
            GeneratedCode = generatedCode,
            DurationBeforeExpiration = durationBeforeExpiration,
            ExpectedNumberOfStudents = expectedNumberOfStudents,
            CurrentNumberOfScannedStudents = 0
        };
    }

    #region Relationships

    public Guid AttendanceId { get; private set; }
    public Guid GeneratedByUserId { get; private set; }

    #endregion

    #region QRCode Info

    public string GeneratedCode { get; private set; } = string.Empty;
    public int DurationBeforeExpiration { get; private set; }
    public int? ExpectedNumberOfStudents { get; private set; }
    public int CurrentNumberOfScannedStudents { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<QRCodeScan> Scans { get; set; } = [];

    #endregion

    #region Domain Behavior

    public DateTime ExpiresAt => CreatedOn.AddMinutes(DurationBeforeExpiration);
    public bool IsExpired => DateTime.UtcNow > ExpiresAt;
    public bool HasCapacity => ExpectedNumberOfStudents is null || CurrentNumberOfScannedStudents < ExpectedNumberOfStudents;

    public void IncrementScannedCount() => CurrentNumberOfScannedStudents++;

    public void DecrementScannedCount()
    {
        if (CurrentNumberOfScannedStudents > 0)
            CurrentNumberOfScannedStudents--;
    }

    #endregion
}
