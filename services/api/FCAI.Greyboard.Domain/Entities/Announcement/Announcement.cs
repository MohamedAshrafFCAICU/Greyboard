using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Announcement;

public class Announcement : Entity<Guid>, IAggregateRoot
{
    protected Announcement() { }

    public static Announcement Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        string content,
        bool isPinned = false,
        bool allowComments = true)
    {
        return new Announcement
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            Content = content,
            IsPinned = isPinned,
            AllowComments = allowComments,
            IsEdited = false
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Announcement Info

    public string Title { get; private set; } = string.Empty;
    public string Content { get; private set; } = string.Empty;
    public bool IsPinned { get; private set; }
    public bool AllowComments { get; private set; }
    public bool IsEdited { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<AnnouncementAttachment> Attachments { get; set; } = [];
    public ICollection<AnnouncementComment> Comments { get; set; } = [];

    #endregion

    #region Domain Behavior

    public void UpdateDetails(string title, string content, bool isPinned, bool allowComments)
    {
        Title = title;
        Content = content;
        IsPinned = isPinned;
        AllowComments = allowComments;
        IsEdited = true;
    }

    public void Pin() => IsPinned = true;
    public void Unpin() => IsPinned = false;
    public void ToggleComments(bool allowComments) => AllowComments = allowComments;
    public void MarkAsEdited() => IsEdited = true;

    #endregion
}
