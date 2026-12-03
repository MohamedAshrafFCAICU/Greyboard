
using System.Linq.Expressions;

namespace Greyboard.Domain.SharedKernel.Specifications;

public interface ISpecification<T>
{

    Expression<Func<T, bool>>? Criteria { get; }


    List<Expression<Func<T, object>>> Includes { get; }


    List<string> IncludeStrings { get; }


    Expression<Func<T, object>>? OrderBy { get; }


    Expression<Func<T, object>>? OrderByDescending { get; }


    List<(Expression<Func<T, object>> Expression, bool IsDescending)> ThenByExpressions { get; }


    int? Take { get; }


    int? Skip { get; }


    bool IsPagingEnabled { get; }


    bool AsNoTracking { get; }


    bool AsSplitQuery { get; }

    bool IgnoreQueryFilters { get; }
}