// Domain/SharedKernel/Interfaces/IPaginatedList.cs
namespace Greyboard.Domain.SharedKernel.Interfaces;

/// <summary>
/// Interface for paginated list results
/// </summary>
public interface IPaginatedList<T>
{
    /// <summary>
    /// Current page items
    /// </summary>
    IReadOnlyList<T> Items { get; }

    /// <summary>
    /// Current page index (1-based)
    /// </summary>
    int PageIndex { get; }

    /// <summary>
    /// Number of items per page
    /// </summary>
    int PageSize { get; }

    /// <summary>
    /// Total number of items across all pages
    /// </summary>
    int TotalCount { get; }

    /// <summary>
    /// Total number of pages
    /// </summary>
    int TotalPages { get; }

    /// <summary>
    /// Whether there is a previous page
    /// </summary>
    bool HasPreviousPage { get; }

    /// <summary>
    /// Whether there is a next page
    /// </summary>
    bool HasNextPage { get; }
}