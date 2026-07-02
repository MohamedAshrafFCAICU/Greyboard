// Infrastructure.Persistence/Context/ApplicationDbContext.cs
using System.Reflection;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Domain.Entities.Announcement;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.UserManagement;
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.DomainEvents;
using Greyboard.Infrastructure.Persistence.Identity;
using MediatR;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.Persistence.Context;

/// <summary>
/// Main application database context with Identity and domain event support.
/// Inherits IdentityDbContext to integrate ASP.NET Core Identity tables
/// while preserving all existing audit, soft-delete, and domain event functionality.
/// </summary>
public class ApplicationDbContext : IdentityDbContext<ApplicationUser, IdentityRole<Guid>, Guid>
{
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly IMediator _mediator;
    private readonly ILogger<ApplicationDbContext> _logger;

    public ApplicationDbContext(
        DbContextOptions<ApplicationDbContext> options,
        IHttpContextAccessor httpContextAccessor,
        IMediator mediator,
        ILogger<ApplicationDbContext> logger) : base(options)
    {
        _httpContextAccessor = httpContextAccessor;
        _mediator = mediator;
        _logger = logger;
    }

    #region DbSets

    public DbSet<UserSession> UserSessions => Set<UserSession>();
    public DbSet<EmailTemplate> EmailTemplates => Set<EmailTemplate>();
    public DbSet<EmailVerificationToken> EmailVerificationTokens => Set<EmailVerificationToken>();

    public DbSet<Course> Courses => Set<Course>();
    public DbSet<CourseEnrollment> CourseEnrollments => Set<CourseEnrollment>();
    public DbSet<MaterialModule> MaterialModules => Set<MaterialModule>();
    public DbSet<CourseMaterial> CourseMaterials => Set<CourseMaterial>();

    public DbSet<Assignment> Assignments => Set<Assignment>();
    public DbSet<AssignmentAttachment> AssignmentAttachments => Set<AssignmentAttachment>();
    public DbSet<AssignmentSubmission> AssignmentSubmissions => Set<AssignmentSubmission>();
    public DbSet<AssignmentSubmissionAttachment> AssignmentSubmissionAttachments => Set<AssignmentSubmissionAttachment>();
    public DbSet<PlagiarismReport> PlagiarismReports => Set<PlagiarismReport>();
    public DbSet<Quiz> Quizzes => Set<Quiz>();
    public DbSet<QuizQuestion> QuizQuestions => Set<QuizQuestion>();
    public DbSet<QuestionOption> QuestionOptions => Set<QuestionOption>();
    public DbSet<QuizSubmission> QuizSubmissions => Set<QuizSubmission>();
    public DbSet<QuestionAnswer> QuestionAnswers => Set<QuestionAnswer>();
    public DbSet<CheatingDetectionReport> CheatingDetectionReports => Set<CheatingDetectionReport>();
    public DbSet<Announcement> Announcements => Set<Announcement>();
    public DbSet<AnnouncementAttachment> AnnouncementAttachments => Set<AnnouncementAttachment>();
    public DbSet<AnnouncementComment> AnnouncementComments => Set<AnnouncementComment>();

    public DbSet<Attendance> Attendances => Set<Attendance>();
    public DbSet<QRCode> QRCodes => Set<QRCode>();
    public DbSet<QRCodeScan> QRCodeScans => Set<QRCodeScan>();
    public DbSet<GradeItem> GradeItems => Set<GradeItem>();
    public DbSet<Grade> Grades => Set<Grade>();

    public DbSet<CalendarEvent> CalendarEvents => Set<CalendarEvent>();
    public DbSet<UserCalendarEvent> UserCalendarEvents => Set<UserCalendarEvent>();

    public DbSet<Greyboard.Domain.Entities.Admin.AuditLog> AuditLogs => Set<Greyboard.Domain.Entities.Admin.AuditLog>();
    public DbSet<Greyboard.Domain.Entities.Admin.SystemAnnouncement> SystemAnnouncements => Set<Greyboard.Domain.Entities.Admin.SystemAnnouncement>();

    public DbSet<Notification> Notifications => Set<Notification>();

    #endregion

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // Identity table configuration (must call base for IdentityDbContext)
        base.OnModelCreating(modelBuilder);

        // Apply all configurations from the assembly
        modelBuilder.ApplyConfigurationsFromAssembly(Assembly.GetExecutingAssembly());

        // Apply global query filters for soft delete
        ApplySoftDeleteQueryFilter(modelBuilder);

        // Configure common properties
        ConfigureCommonProperties(modelBuilder);
    }

    protected override void OnConfiguring(DbContextOptionsBuilder optionsBuilder)
    {
        base.OnConfiguring(optionsBuilder);

        // Configure warnings
        optionsBuilder.ConfigureWarnings(warnings =>
        {
            warnings.Ignore(CoreEventId.DetachedLazyLoadingWarning);
            warnings.Log(RelationalEventId.QueryPossibleUnintendedUseOfEqualsWarning);
        });

        // Enable sensitive data logging in development
#if DEBUG
        optionsBuilder.EnableSensitiveDataLogging();
        optionsBuilder.EnableDetailedErrors();
#endif
    }

    public override async Task<int> SaveChangesAsync(CancellationToken cancellationToken = default)
    {
        var currentUser = GetCurrentUser();
        var currentTime = DateTime.UtcNow;

        // Process all tracked entities
        var entries = ChangeTracker.Entries()
            .Where(e => e.Entity is Entity<int> || e.Entity is Entity<Guid> || e.Entity is CourseEnrollment)
            .ToList();

        foreach (var entry in entries)
        {
            ProcessEntityEntry(entry, currentUser, currentTime);
        }

        try
        {
            var result = await base.SaveChangesAsync(cancellationToken);

            // Publish domain events after successful save
            if (result > 0)
            {
                await PublishDomainEventsAsync(cancellationToken);
            }

            return result;
        }
        catch (DbUpdateConcurrencyException ex)
        {
            _logger.LogError(ex, "Concurrency conflict occurred while saving changes");
            throw;
        }
        catch (DbUpdateException ex)
        {
            _logger.LogError(ex, "Database update error occurred while saving changes");
            throw;
        }
    }

    /// <summary>
    /// Saves changes without publishing domain events (for special cases)
    /// </summary>
    public async Task<int> SaveChangesWithoutEventsAsync(CancellationToken cancellationToken = default)
    {
        var currentUser = GetCurrentUser();
        var currentTime = DateTime.UtcNow;

        var entries = ChangeTracker.Entries()
            .Where(e => e.Entity is Entity<int> || e.Entity is Entity<Guid> || e.Entity is CourseEnrollment)
            .ToList();

        foreach (var entry in entries)
        {
            ProcessEntityEntry(entry, currentUser, currentTime);
        }

        return await base.SaveChangesAsync(cancellationToken);
    }

    private void ProcessEntityEntry(EntityEntry entry, string currentUser, DateTime currentTime)
    {
        switch (entry.State)
        {
            case EntityState.Added:
                SetCreatedProperties(entry, currentUser, currentTime);
                break;

            case EntityState.Modified:
                SetModifiedProperties(entry, currentUser, currentTime);
                break;

            case EntityState.Deleted:
                // Convert hard delete to soft delete
                if (entry.Entity is Entity<int> intEntity)
                {
                    entry.State = EntityState.Modified;
                    intEntity.IsDeleted = true;
                    intEntity.DeletedOn = currentTime;
                    intEntity.DeletedBy = currentUser;
                    intEntity.LastModifiedOn = currentTime;
                    intEntity.LastModifiedBy = currentUser;
                }
                else if (entry.Entity is Entity<Guid> guidEntity)
                {
                    entry.State = EntityState.Modified;
                    guidEntity.IsDeleted = true;
                    guidEntity.DeletedOn = currentTime;
                    guidEntity.DeletedBy = currentUser;
                    guidEntity.LastModifiedOn = currentTime;
                    guidEntity.LastModifiedBy = currentUser;
                }
                else if (entry.Entity is CourseEnrollment enrollmentToDelete)
                {
                    entry.State = EntityState.Modified;
                    enrollmentToDelete.IsDeleted = true;
                    enrollmentToDelete.DeletedOn = currentTime;
                    enrollmentToDelete.DeletedBy = currentUser;
                    enrollmentToDelete.LastModifiedOn = currentTime;
                    enrollmentToDelete.LastModifiedBy = currentUser;
                }
                break;
        }
    }

    private static void SetCreatedProperties(EntityEntry entry, string currentUser, DateTime currentTime)
    {
        if (entry.Entity is Entity<int> intEntity)
        {
            intEntity.CreatedOn = currentTime;
            intEntity.CreatedBy = currentUser;
            intEntity.LastModifiedOn = currentTime;
            intEntity.LastModifiedBy = currentUser;
        }
        else if (entry.Entity is Entity<Guid> guidEntity)
        {
            guidEntity.CreatedOn = currentTime;
            guidEntity.CreatedBy = currentUser;
            guidEntity.LastModifiedOn = currentTime;
            guidEntity.LastModifiedBy = currentUser;
        }
        else if (entry.Entity is CourseEnrollment enrollment)
        {
            enrollment.CreatedOn = currentTime;
            enrollment.CreatedBy = currentUser;
            enrollment.LastModifiedOn = currentTime;
            enrollment.LastModifiedBy = currentUser;
        }
    }

    private static void SetModifiedProperties(EntityEntry entry, string currentUser, DateTime currentTime)
    {
        if (entry.Entity is Entity<int> intEntity)
        {
            intEntity.LastModifiedOn = currentTime;
            intEntity.LastModifiedBy = currentUser;

            // Prevent modification of audit fields
            entry.Property(nameof(Entity<int>.CreatedOn)).IsModified = false;
            entry.Property(nameof(Entity<int>.CreatedBy)).IsModified = false;
        }
        else if (entry.Entity is Entity<Guid> guidEntity)
        {
            guidEntity.LastModifiedOn = currentTime;
            guidEntity.LastModifiedBy = currentUser;

            entry.Property(nameof(Entity<Guid>.CreatedOn)).IsModified = false;
            entry.Property(nameof(Entity<Guid>.CreatedBy)).IsModified = false;
        }
        else if (entry.Entity is CourseEnrollment enrollment)
        {
            enrollment.LastModifiedOn = currentTime;
            enrollment.LastModifiedBy = currentUser;

            entry.Property(nameof(CourseEnrollment.CreatedOn)).IsModified = false;
            entry.Property(nameof(CourseEnrollment.CreatedBy)).IsModified = false;
        }
    }

    private async Task PublishDomainEventsAsync(CancellationToken cancellationToken)
    {
        // Get all entities with domain events
        var entitiesWithEvents = ChangeTracker.Entries()
            .Where(e => e.Entity is Entity<int> entity && entity.DomainEvents.Count > 0)
            .Select(e => (Entity<int>)e.Entity)
            .ToList();

        var entitiesWithEventsGuid = ChangeTracker.Entries()
            .Where(e => e.Entity is Entity<Guid> entity && entity.DomainEvents.Count > 0)
            .Select(e => (Entity<Guid>)e.Entity)
            .ToList();

        // Collect all domain events
        var domainEvents = new List<IDomainEvent>();

        foreach (var entity in entitiesWithEvents)
        {
            domainEvents.AddRange(entity.GetDomainEventsAndClear());
        }

        foreach (var entity in entitiesWithEventsGuid)
        {
            domainEvents.AddRange(entity.GetDomainEventsAndClear());
        }

        // Publish each event
        foreach (var domainEvent in domainEvents)
        {
            try
            {
                _logger.LogDebug("Publishing domain event: {EventType}", domainEvent.EventType);
                await _mediator.Publish(domainEvent, cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error publishing domain event {EventType}", domainEvent.EventType);
                // Depending on requirements, you might want to throw or continue
            }
        }
    }

    private string GetCurrentUser()
    {
        var httpContext = _httpContextAccessor.HttpContext;

        if (httpContext?.User?.Identity?.IsAuthenticated == true)
        {
            return httpContext.User.FindFirst(SystemConstants.ClaimTypes.UserFullName)?.Value
                ?? httpContext.User.FindFirst(SystemConstants.ClaimTypes.UserName)?.Value
                ?? httpContext.User.Identity.Name
                ?? SystemConstants.SystemUser;
        }

        return SystemConstants.SystemUser;
    }

    private static void ApplySoftDeleteQueryFilter(ModelBuilder modelBuilder)
    {
        foreach (var entityType in modelBuilder.Model.GetEntityTypes())
        {
            if (typeof(Entity<int>).IsAssignableFrom(entityType.ClrType) ||
                typeof(Entity<Guid>).IsAssignableFrom(entityType.ClrType))
            {
                var parameter = System.Linq.Expressions.Expression.Parameter(entityType.ClrType, "e");
                var property = System.Linq.Expressions.Expression.Property(parameter, nameof(Entity<int>.IsDeleted));
                var filter = System.Linq.Expressions.Expression.Not(property);
                var lambda = System.Linq.Expressions.Expression.Lambda(filter, parameter);

                modelBuilder.Entity(entityType.ClrType).HasQueryFilter(lambda);
            }
        }
    }

    private static void ConfigureCommonProperties(ModelBuilder modelBuilder)
    {
        foreach (var entityType in modelBuilder.Model.GetEntityTypes())
        {
            // Configure string properties with max length
            var stringProperties = entityType.GetProperties()
                .Where(p => p.ClrType == typeof(string) && p.GetMaxLength() == null);

            foreach (var property in stringProperties)
            {
                property.SetMaxLength(256);
            }

            // Configure decimal properties with precision
            var decimalProperties = entityType.GetProperties()
                .Where(p => p.ClrType == typeof(decimal) || p.ClrType == typeof(decimal?));

            foreach (var property in decimalProperties)
            {
                property.SetPrecision(18);
                property.SetScale(2);
            }
        }
    }
}