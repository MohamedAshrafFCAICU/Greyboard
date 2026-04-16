// Domain/SharedKernel/Specifications/ISpecification.cs
using System.Linq.Expressions;

namespace Greyboard.Domain.SharedKernel.Specifications;

/// <summary>
/// Specification pattern interface for complex queries
/// </summary>
public interface ISpecification<T>
{
    /// <summary>
    /// Filter criteria
    /// </summary>
    Expression<Func<T, bool>>? Criteria { get; }

    /// <summary>
    /// Include expressions for related entities
    /// </summary>
    List<Expression<Func<T, object>>> Includes { get; }

    /// <summary>
    /// Include strings for related entities (for ThenInclude support)
    /// </summary>
    List<string> IncludeStrings { get; }

    /// <summary>
    /// Order by expression (ascending)
    /// </summary>
    Expression<Func<T, object>>? OrderBy { get; }

    /// <summary>
    /// Order by expression (descending)
    /// </summary>
    Expression<Func<T, object>>? OrderByDescending { get; }

    /// <summary>
    /// Additional ordering expressions
    /// </summary>
    List<(Expression<Func<T, object>> Expression, bool IsDescending)> ThenByExpressions { get; }

    /// <summary>
    /// Number of items to take
    /// </summary>
    int? Take { get; }

    /// <summary>
    /// Number of items to skip
    /// </summary>
    int? Skip { get; }

    /// <summary>
    /// Whether paging is enabled
    /// </summary>
    bool IsPagingEnabled { get; }

    /// <summary>
    /// Whether to disable tracking
    /// </summary>
    bool AsNoTracking { get; }

    /// <summary>
    /// Whether to split queries for includes
    /// </summary>
    bool AsSplitQuery { get; }

    /// <summary>
    /// Whether to ignore query filters (like soft delete)
    /// </summary>
    bool IgnoreQueryFilters { get; }
}