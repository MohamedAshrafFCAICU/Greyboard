
using Greyboard.Domain.SharedKernel.Base;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations;


public abstract class BaseEntityConfiguration<TEntity> : IEntityTypeConfiguration<TEntity>
    where TEntity : Entity<int>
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