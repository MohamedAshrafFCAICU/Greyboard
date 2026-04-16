// Domain/SharedKernel/Specifications/BaseSpecification.cs
using System.Linq.Expressions;

namespace Greyboard.Domain.SharedKernel.Specifications;

/// <summary>
/// Base implementation of specification pattern
/// </summary>
public abstract class BaseSpecification<T> : ISpecification<T>
{
    public Expression<Func<T, bool>>? Criteria { get; private set; }
    public List<Expression<Func<T, object>>> Includes { get; } = [];
    public List<string> IncludeStrings { get; } = [];
    public Expression<Func<T, object>>? OrderBy { get; private set; }
    public Expression<Func<T, object>>? OrderByDescending { get; private set; }
    public List<(Expression<Func<T, object>> Expression, bool IsDescending)> ThenByExpressions { get; } = [];
    public int? Take { get; private set; }
    public int? Skip { get; private set; }
    public bool IsPagingEnabled { get; private set; }
    public bool AsNoTracking { get; private set; } = true;
    public bool AsSplitQuery { get; private set; }
    public bool IgnoreQueryFilters { get; private set; }

    protected BaseSpecification() { }

    protected BaseSpecification(Expression<Func<T, bool>> criteria)
    {
        Criteria = criteria;
    }

    protected virtual void AddCriteria(Expression<Func<T, bool>> criteria)
    {
        Criteria = criteria;
    }

    protected virtual void AddInclude(Expression<Func<T, object>> includeExpression)
    {
        Includes.Add(includeExpression);
    }

    protected virtual void AddInclude(string includeString)
    {
        IncludeStrings.Add(includeString);
    }

    protected virtual void ApplyOrderBy(Expression<Func<T, object>> orderByExpression)
    {
        OrderBy = orderByExpression;
    }

    protected virtual void ApplyOrderByDescending(Expression<Func<T, object>> orderByDescExpression)
    {
        OrderByDescending = orderByDescExpression;
    }

    protected virtual void AddThenBy(Expression<Func<T, object>> thenByExpression, bool isDescending = false)
    {
        ThenByExpressions.Add((thenByExpression, isDescending));
    }

    protected virtual void ApplyPaging(int skip, int take)
    {
        Skip = skip;
        Take = take;
        IsPagingEnabled = true;
    }

    protected virtual void ApplyNoTracking(bool noTracking = true)
    {
        AsNoTracking = noTracking;
    }

    protected virtual void ApplySplitQuery(bool splitQuery = true)
    {
        AsSplitQuery = splitQuery;
    }

    protected virtual void ApplyIgnoreQueryFilters(bool ignoreFilters = true)
    {
        IgnoreQueryFilters = ignoreFilters;
    }
}