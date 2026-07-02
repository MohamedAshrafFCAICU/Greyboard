
using Greyboard.Domain.SharedKernel.Base;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Extensions;


public static class ModelBuilderExtensions
{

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

        builder.HasIndex(e => e.IsDeleted);
        builder.HasIndex(e => e.CreatedOn);
    }


    public static void ConfigureSoftDelete<TEntity, TKey>(this EntityTypeBuilder<TEntity> builder)
        where TEntity : Entity<TKey>
        where TKey : IEquatable<TKey>
    {
        builder.HasQueryFilter(e => !e.IsDeleted);
    }


    public static void SeedData<TEntity>(this EntityTypeBuilder<TEntity> builder, params TEntity[] data)
        where TEntity : class
    {
        builder.HasData(data);
    }
}