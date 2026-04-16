// Infrastructure.Persistence/Repositories/SpecificationEvaluator.cs
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Specifications;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

/// <summary>
/// Evaluates specifications and builds the corresponding query
/// </summary>
public static class SpecificationEvaluator<TEntity, TKey>
    where TEntity : Entity<TKey>
    where TKey : IEquatable<TKey>
{
    public static IQueryable<TEntity> GetQuery(IQueryable<TEntity> inputQuery, ISpecification<TEntity> specification)
    {
        var query = inputQuery;

        // Apply AsNoTracking
        if (specification.AsNoTracking)
        {
            query = query.AsNoTracking();
        }

        // Apply AsSplitQuery
        if (specification.AsSplitQuery)
        {
            query = query.AsSplitQuery();
        }

        // Ignore query filters (like soft delete)
        if (specification.IgnoreQueryFilters)
        {
            query = query.IgnoreQueryFilters();
        }

        // Apply criteria/filter
        if (specification.Criteria != null)
        {
            query = query.Where(specification.Criteria);
        }

        // Apply includes (expression-based)
        query = specification.Includes
            .Aggregate(query, (current, include) => current.Include(include));

        // Apply includes (string-based for ThenInclude support)
        query = specification.IncludeStrings
            .Aggregate(query, (current, include) => current.Include(include));

        // Apply ordering
        if (specification.OrderBy != null)
        {
            query = query.OrderBy(specification.OrderBy);

            // Apply ThenBy
            foreach (var (expression, isDescending) in specification.ThenByExpressions)
            {
                query = isDescending
                    ? ((IOrderedQueryable<TEntity>)query).ThenByDescending(expression)
                    : ((IOrderedQueryable<TEntity>)query).ThenBy(expression);
            }
        }
        else if (specification.OrderByDescending != null)
        {
            query = query.OrderByDescending(specification.OrderByDescending);

            // Apply ThenBy
            foreach (var (expression, isDescending) in specification.ThenByExpressions)
            {
                query = isDescending
                    ? ((IOrderedQueryable<TEntity>)query).ThenByDescending(expression)
                    : ((IOrderedQueryable<TEntity>)query).ThenBy(expression);
            }
        }

        // Apply paging
        if (specification.IsPagingEnabled)
        {
            if (specification.Skip.HasValue)
            {
                query = query.Skip(specification.Skip.Value);
            }

            if (specification.Take.HasValue)
            {
                query = query.Take(specification.Take.Value);
            }
        }

        return query;
    }
}