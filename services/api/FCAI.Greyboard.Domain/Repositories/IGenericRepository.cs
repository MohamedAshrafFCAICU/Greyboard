
using System.Linq.Expressions;
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Specifications;

namespace FCAI.Greyboard.Domain.Repositories;


public interface IGenericRepository<TEntity, TKey>
    where TEntity : Entity<TKey>
    where TKey : IEquatable<TKey>
{
    #region Read Operations


    Task<TEntity?> GetByIdAsync(TKey id, CancellationToken cancellationToken = default);


    Task<TEntity?> GetByIdAsync(TKey id, bool trackChanges = false,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    Task<TEntity?> GetByIdForUpdateAsync(TKey id, CancellationToken cancellationToken = default);

    Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default);

    Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    Task<IReadOnlyList<TEntity>> GetAsync(ISpecification<TEntity> specification,
        CancellationToken cancellationToken = default);

    Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes);

    Task<TEntity?> GetFirstOrDefaultWithDeletedAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);
    Task<TEntity?> GetSingleOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    #endregion

    #region Pagination

    Task<IPaginatedList<TEntity>> GetPagedAsync(int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default);

    Task<IPaginatedList<TEntity>> GetPagedAsync(Expression<Func<TEntity, bool>> predicate,
        int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default);

    Task<IPaginatedList<TEntity>> GetPagedAsync(ISpecification<TEntity> specification,
        int pageIndex, int pageSize,
        CancellationToken cancellationToken = default);

    #endregion

    #region Write Operations

    Task<TEntity> AddAsync(TEntity entity, CancellationToken cancellationToken = default);

    Task<IEnumerable<TEntity>> AddRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default);

    TEntity Update(TEntity entity);

    IEnumerable<TEntity> UpdateRange(IEnumerable<TEntity> entities);

    void Delete(TEntity entity);

    void DeleteRange(IEnumerable<TEntity> entities);

    void HardDelete(TEntity entity);

    void HardDeleteRange(IEnumerable<TEntity> entities);

    #endregion

    #region Utility Operations

    Task<bool> ExistsAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default);

    Task<int> CountAsync(Expression<Func<TEntity, bool>>? predicate = null,
        CancellationToken cancellationToken = default);

    Task<TEntity?> RefreshAsync(TEntity entity, CancellationToken cancellationToken = default);

    Task<IEnumerable<TEntity>> RefreshRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default);

    IQueryable<TEntity> GetQueryable(bool trackChanges = false);

    Task<IReadOnlyList<TEntity>> ExecuteRawSqlAsync(string sql,
        CancellationToken cancellationToken = default,
        params object[] parameters);

    #endregion
}