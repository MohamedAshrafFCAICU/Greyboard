
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Specifications;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;


public static class SpecificationEvaluator<TEntity, TKey>
    where TEntity : Entity<TKey>
    where TKey : IEquatable<TKey>
{
    public static IQueryable<TEntity> GetQuery(IQueryable<TEntity> inputQuery, ISpecification<TEntity> specification)
    {
        var query = inputQuery;

        if (specification.AsNoTracking)
        {
            query = query.AsNoTracking();
        }

        if (specification.AsSplitQuery)
        {
            query = query.AsSplitQuery();
        }

        if (specification.IgnoreQueryFilters)
        {
            query = query.IgnoreQueryFilters();
        }

        if (specification.Criteria != null)
        {
            query = query.Where(specification.Criteria);
        }

        query = specification.Includes
            .Aggregate(query, (current, include) => current.Include(include));

        query = specification.IncludeStrings
            .Aggregate(query, (current, include) => current.Include(include));

        if (specification.OrderBy != null)
        {
            query = query.OrderBy(specification.OrderBy);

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

            foreach (var (expression, isDescending) in specification.ThenByExpressions)
            {
                query = isDescending
                    ? ((IOrderedQueryable<TEntity>)query).ThenByDescending(expression)
                    : ((IOrderedQueryable<TEntity>)query).ThenBy(expression);
            }
        }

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