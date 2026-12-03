using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Attendance;

public class QRCodeScan : Entity<Guid>
{
    protected QRCodeScan() { }

    public static QRCodeScan Create(
        Guid qrCodeId,
        Guid studentUserId)
    {
        return new QRCodeScan
        {
            Id = Guid.NewGuid(),
            QRCodeId = qrCodeId,
            StudentUserId = studentUserId
        };
    }

    #region Relationships

    public Guid QRCodeId { get; private set; }
    public Guid StudentUserId { get; private set; }

    #endregion
}
