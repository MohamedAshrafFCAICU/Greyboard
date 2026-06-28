using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Announcement;

public class AnnouncementComment : Entity<Guid>
{
    protected AnnouncementComment() { }

    public static AnnouncementComment Create(
        Guid announcementId,
        Guid userId,
        string content,
        Guid? parentCommentId = null)
    {
        return new AnnouncementComment
        {
            Id = Guid.NewGuid(),
            AnnouncementId = announcementId,
            UserId = userId,
            Content = content,
            ParentCommentId = parentCommentId,
            IsPinned = false,
            IsEdited = false
        };
    }

    #region Relationships

    public Guid AnnouncementId { get; private set; }
    public Guid UserId { get; private set; }
    public Guid? ParentCommentId { get; private set; }

    #endregion

    #region Comment Details

    public string Content { get; private set; } = string.Empty;
    public bool IsPinned { get; private set; }
    public bool IsEdited { get; private set; }

    #endregion

    #region Navigation Properties

    public Announcement Announcement { get; private set; } = null!;
    public AnnouncementComment? ParentComment { get; private set; }
    public ICollection<AnnouncementComment> Replies { get; set; } = [];

    #endregion

    #region Domain Behavior

    public void UpdateContent(string content)
    {
        Content = content;
        IsEdited = true;
    }

    public void Pin() => IsPinned = true;
    public void Unpin() => IsPinned = false;
    public void MarkAsEdited() => IsEdited = true;

    #endregion
}
