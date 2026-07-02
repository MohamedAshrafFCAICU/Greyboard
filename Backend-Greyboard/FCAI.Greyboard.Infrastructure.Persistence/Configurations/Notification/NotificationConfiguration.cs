using Greyboard.Domain.Entities.Notifications;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations.Notification;

public class NotificationConfiguration : BaseGuidEntityConfiguration<Domain.Entities.Notifications.Notification>
{
    protected override void ConfigureEntity(EntityTypeBuilder<Domain.Entities.Notifications.Notification> builder)
    {
        builder.ToTable("Notifications");
        
        builder.Property(n => n.CourseName).IsRequired().HasMaxLength(256);
        builder.Property(n => n.Type).IsRequired().HasConversion<int>();
        builder.Property(n => n.Title).IsRequired().HasMaxLength(256);
        builder.Property(n => n.Message).IsRequired().HasMaxLength(1000);
        builder.Property(n => n.IsRead).IsRequired().HasDefaultValue(false);
        
        // Index: UserId + IsRead + CreatedOn — this is THE primary query pattern
        builder.HasIndex(n => new { n.UserId, n.IsRead, n.CreatedOn })
            .HasDatabaseName("IX_Notifications_UserId_IsRead_CreatedOn");
            
        // Index for dedup checks in background jobs: Type + ResourceId + CourseId
        builder.HasIndex(n => new { n.Type, n.ResourceId, n.CourseId })
            .HasDatabaseName("IX_Notifications_Type_ResourceId_CourseId");
    }
}
