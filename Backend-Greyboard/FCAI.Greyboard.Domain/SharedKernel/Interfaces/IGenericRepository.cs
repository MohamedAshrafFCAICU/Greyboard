// Domain/SharedKernel/Interfaces/IGenericRepository.cs
using System.Linq.Expressions;
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Specifications;

namespace Greyboard.Domain.SharedKernel.Interfaces;

/// <summary>
/// Generic repository interface for CRUD operations
/// </summary>
/// <typeparam name="TEntity">Entity type</typeparam>
/// <typeparam name="TKey">Primary key type</typeparam>
public interface IGenericRepository<TEntity, TKey>
    where TEntity : Entity<TKey>
    where TKey : IEquatable<TKey>
{
    #region Read Operations

    /// <summary>
    /// Gets an entity by its primary key
    /// </summary>
    Task<TEntity?> GetByIdAsync(TKey id, CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets an entity by its primary key with optional includes
    /// </summary>
    Task<TEntity?> GetByIdAsync(TKey id, bool trackChanges = false,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    /// <summary>
    /// Gets an entity by its primary key for update (with tracking)
    /// </summary>
    Task<TEntity?> GetByIdForUpdateAsync(TKey id, CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets all entities
    /// </summary>
    Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets all entities with optional includes
    /// </summary>
    Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    /// <summary>
    /// Gets entities matching a predicate
    /// </summary>
    Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets entities matching a predicate with includes
    /// </summary>
    Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    /// <summary>
    /// Gets entities using a specification pattern
    /// </summary>
    Task<IReadOnlyList<TEntity>> GetAsync(ISpecification<TEntity> specification,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets the first entity matching a predicate or null
    /// </summary>
    Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets the first entity matching a predicate or null with includes
    /// </summary>
    Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    /// <summary>
    /// Gets the first entity matching a predicate, including soft-deleted entities
    /// </summary>
    Task<TEntity?> GetFirstOrDefaultWithDeletedAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets a single entity matching a predicate (throws if more than one)
    /// </summary>
    Task<TEntity?> GetSingleOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    #endregion

    #region Pagination

    /// <summary>
    /// Gets a paginated list of entities
    /// </summary>
    Task<IPaginatedList<TEntity>> GetPagedAsync(int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets a paginated list of entities matching a predicate
    /// </summary>
    Task<IPaginatedList<TEntity>> GetPagedAsync(Expression<Func<TEntity, bool>> predicate,
        int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets a paginated list using specification pattern
    /// </summary>
    Task<IPaginatedList<TEntity>> GetPagedAsync(ISpecification<TEntity> specification,
        int pageIndex, int pageSize,
        CancellationToken cancellationToken = default);

    #endregion

    #region Write Operations

    /// <summary>
    /// Adds a new entity
    /// </summary>
    Task<TEntity> AddAsync(TEntity entity, CancellationToken cancellationToken = default);

    /// <summary>
    /// Adds multiple entities
    /// </summary>
    Task<IEnumerable<TEntity>> AddRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Updates an existing entity
    /// </summary>
    TEntity Update(TEntity entity);

    /// <summary>
    /// Updates multiple entities
    /// </summary>
    IEnumerable<TEntity> UpdateRange(IEnumerable<TEntity> entities);

    /// <summary>
    /// Deletes an entity (soft delete by default)
    /// </summary>
    void Delete(TEntity entity);

    /// <summary>
    /// Deletes multiple entities
    /// </summary>
    void DeleteRange(IEnumerable<TEntity> entities);

    /// <summary>
    /// Hard deletes an entity permanently
    /// </summary>
    void HardDelete(TEntity entity);

    /// <summary>
    /// Hard deletes multiple entities permanently
    /// </summary>
    void HardDeleteRange(IEnumerable<TEntity> entities);

    #endregion

    #region Utility Operations

    /// <summary>
    /// Checks if any entity matches the predicate
    /// </summary>
    Task<bool> ExistsAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Counts entities matching the predicate
    /// </summary>
    Task<int> CountAsync(Expression<Func<TEntity, bool>>? predicate = null,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Refreshes an entity from the database
    /// </summary>
    Task<TEntity?> RefreshAsync(TEntity entity, CancellationToken cancellationToken = default);

    /// <summary>
    /// Refreshes multiple entities from the database
    /// </summary>
    Task<IEnumerable<TEntity>> RefreshRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default);

    /// <summary>
    /// Gets the queryable for custom queries
    /// </summary>
    IQueryable<TEntity> GetQueryable(bool trackChanges = false);

    /// <summary>
    /// Executes raw SQL query
    /// </summary>
    Task<IReadOnlyList<TEntity>> ExecuteRawSqlAsync(string sql,
        CancellationToken cancellationToken = default,
        params object[] parameters);

    #endregion
}