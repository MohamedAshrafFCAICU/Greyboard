// Infrastructure.Persistence/Extensions/ModelBuilderExtensions.cs
using Greyboard.Domain.SharedKernel.Base;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Extensions;

/// <summary>
/// Extension methods for ModelBuilder configuration
/// </summary>
public static class ModelBuilderExtensions
{
    /// <summary>
    /// Configures common audit properties for an entity
    /// </summary>
    public static void ConfigureAuditProperties<TEntity, TKey>(this EntityTypeBuilder<TEntity> builder)
        where TEntity : Entity<TKey>
        where TKey : IEquatable<TKey>
    {
        builder.Property(e => e.CreatedBy)
            .HasMaxLength(256)
            .IsRequired();

        builder.Property(e => e.CreatedOn)
            .IsRequired();

        builder.Property(e => e.LastModifiedBy)
            .HasMaxLength(256);

        builder.Property(e => e.DeletedBy)
            .HasMaxLength(256);

        builder.Property(e => e.RowVersion)
            .IsRowVersion();

        // Create indexes for common query patterns
        builder.HasIndex(e => e.IsDeleted);
        builder.HasIndex(e => e.CreatedOn);
    }

    /// <summary>
    /// Configures soft delete query filter
    /// </summary>
    public static void ConfigureSoftDelete<TEntity, TKey>(this EntityTypeBuilder<TEntity> builder)
        where TEntity : Entity<TKey>
        where TKey : IEquatable<TKey>
    {
        builder.HasQueryFilter(e => !e.IsDeleted);
    }

    /// <summary>
    /// Seeds data for an entity
    /// </summary>
    public static void SeedData<TEntity>(this EntityTypeBuilder<TEntity> builder, params TEntity[] data)
        where TEntity : class
    {
        builder.HasData(data);
    }
}