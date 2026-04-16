// Infrastructure.Persistence/Configurations/BaseEntityConfiguration.cs
using Greyboard.Domain.SharedKernel.Base;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations;

/// <summary>
/// Base configuration for entities with int key
/// </summary>
public abstract class BaseEntityConfiguration<TEntity> : IEntityTypeConfiguration<TEntity>
    where TEntity : Entity<int>
{
    public virtual void Configure(EntityTypeBuilder<TEntity> builder)
    {
        // Primary key
        builder.HasKey(e => e.Id);

        builder.Property(e => e.Id)
            .ValueGeneratedOnAdd();

        // Audit properties
        builder.Property(e => e.CreatedBy)
            .HasMaxLength(256)
            .IsRequired();

        builder.Property(e => e.CreatedOn)
            .IsRequired();

        builder.Property(e => e.LastModifiedBy)
            .HasMaxLength(256);

        builder.Property(e => e.DeletedBy)
            .HasMaxLength(256);

        // Concurrency token
        builder.Property(e => e.RowVersion)
            .IsRowVersion();

        // Ignore domain events (not mapped to database)
        builder.Ignore(e => e.DomainEvents);

        // Indexes
        builder.HasIndex(e => e.IsDeleted);
        builder.HasIndex(e => e.CreatedOn);

        // Apply entity-specific configuration
        ConfigureEntity(builder);
    }

    /// <summary>
    /// Override to add entity-specific configuration
    /// </summary>
    protected abstract void ConfigureEntity(EntityTypeBuilder<TEntity> builder);
}

/// <summary>
/// Base configuration for entities with Guid key
/// </summary>
public abstract class BaseGuidEntityConfiguration<TEntity> : IEntityTypeConfiguration<TEntity>
    where TEntity : Entity<Guid>
{
    public virtual void Configure(EntityTypeBuilder<TEntity> builder)
    {
        builder.HasKey(e => e.Id);

        builder.Property(e => e.Id)
            .ValueGeneratedOnAdd();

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

        builder.Ignore(e => e.DomainEvents);

        builder.HasIndex(e => e.IsDeleted);
        builder.HasIndex(e => e.CreatedOn);

        ConfigureEntity(builder);
    }

    protected abstract void ConfigureEntity(EntityTypeBuilder<TEntity> builder);
}