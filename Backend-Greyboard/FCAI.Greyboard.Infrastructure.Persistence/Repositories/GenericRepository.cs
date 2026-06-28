// Infrastructure.Persistence/Repositories/GenericRepository.cs
using System.Linq.Expressions;
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Domain.SharedKernel.Specifications;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

/// <summary>
/// Generic repository implementation with comprehensive CRUD operations
/// </summary>
public class GenericRepository<TEntity, TKey> : IGenericRepository<TEntity, TKey>
    where TEntity : Entity<TKey>
    where TKey : IEquatable<TKey>
{
    protected readonly ApplicationDbContext _context;
    protected readonly DbSet<TEntity> _dbSet;

    public GenericRepository(ApplicationDbContext context)
    {
        _context = context;
        _dbSet = context.Set<TEntity>();
    }

    #region Read Operations

    public virtual async Task<TEntity?> GetByIdAsync(TKey id, CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .AsNoTracking()
            .FirstOrDefaultAsync(e => e.Id.Equals(id), cancellationToken);
    }

    public virtual async Task<TEntity?> GetByIdAsync(TKey id, bool trackChanges = false,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes)
    {
        IQueryable<TEntity> query = _dbSet;

        if (!trackChanges)
        {
            query = query.AsNoTracking();
        }

        foreach (var include in includes)
        {
            query = query.Include(include);
        }

        return await query.FirstOrDefaultAsync(e => e.Id.Equals(id), cancellationToken);
    }

    public virtual async Task<TEntity?> GetByIdForUpdateAsync(TKey id, CancellationToken cancellationToken = default)
    {
        return await _dbSet.FirstOrDefaultAsync(e => e.Id.Equals(id), cancellationToken);
    }

    public virtual async Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .AsNoTracking()
            .ToListAsync(cancellationToken);
    }

    public virtual async Task<IReadOnlyList<TEntity>> GetAllAsync(CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes)
    {
        IQueryable<TEntity> query = _dbSet.AsNoTracking();

        foreach (var include in includes)
        {
            query = query.Include(include);
        }

        return await query.ToListAsync(cancellationToken);
    }

    public virtual async Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .AsNoTracking()
            .Where(predicate)
            .ToListAsync(cancellationToken);
    }

    public virtual async Task<IReadOnlyList<TEntity>> GetAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes)
    {
        IQueryable<TEntity> query = _dbSet.AsNoTracking().Where(predicate);

        foreach (var include in includes)
        {
            query = query.Include(include);
        }

        return await query.ToListAsync(cancellationToken);
    }

    public virtual async Task<IReadOnlyList<TEntity>> GetAsync(ISpecification<TEntity> specification,
        CancellationToken cancellationToken = default)
    {
        var query = ApplySpecification(specification);
        return await query.ToListAsync(cancellationToken);
    }

    public virtual async Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .AsNoTracking()
            .FirstOrDefaultAsync(predicate, cancellationToken);
    }

    public virtual async Task<TEntity?> GetFirstOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default,
        params Expression<Func<TEntity, object>>[] includes)
    {
        IQueryable<TEntity> query = _dbSet.AsNoTracking();

        foreach (var include in includes)
        {
            query = query.Include(include);
        }

        return await query.FirstOrDefaultAsync(predicate, cancellationToken);
    }

    public virtual async Task<TEntity?> GetFirstOrDefaultWithDeletedAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .IgnoreQueryFilters()
            .FirstOrDefaultAsync(predicate, cancellationToken);
    }

    public virtual async Task<TEntity?> GetSingleOrDefaultAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default)
    {
        return await _dbSet
            .AsNoTracking()
            .SingleOrDefaultAsync(predicate, cancellationToken);
    }

    #endregion

    #region Pagination

    public virtual async Task<IPaginatedList<TEntity>> GetPagedAsync(int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default)
    {
        IQueryable<TEntity> query = _dbSet.AsNoTracking();

        if (orderBy != null)
        {
            query = ascending ? query.OrderBy(orderBy) : query.OrderByDescending(orderBy);
        }

        return await CreatePaginatedListAsync(query, pageIndex, pageSize, cancellationToken);
    }

    public virtual async Task<IPaginatedList<TEntity>> GetPagedAsync(Expression<Func<TEntity, bool>> predicate,
        int pageIndex, int pageSize,
        Expression<Func<TEntity, object>>? orderBy = null,
        bool ascending = true,
        CancellationToken cancellationToken = default)
    {
        IQueryable<TEntity> query = _dbSet.AsNoTracking().Where(predicate);

        if (orderBy != null)
        {
            query = ascending ? query.OrderBy(orderBy) : query.OrderByDescending(orderBy);
        }

        return await CreatePaginatedListAsync(query, pageIndex, pageSize, cancellationToken);
    }

    public virtual async Task<IPaginatedList<TEntity>> GetPagedAsync(ISpecification<TEntity> specification,
        int pageIndex, int pageSize,
        CancellationToken cancellationToken = default)
    {
        var query = ApplySpecification(specification);
        return await CreatePaginatedListAsync(query, pageIndex, pageSize, cancellationToken);
    }

    #endregion

    #region Write Operations

    public virtual async Task<TEntity> AddAsync(TEntity entity, CancellationToken cancellationToken = default)
    {
        var entry = await _dbSet.AddAsync(entity, cancellationToken);
        return entry.Entity;
    }

    public virtual async Task<IEnumerable<TEntity>> AddRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default)
    {
        var entityList = entities.ToList();
        await _dbSet.AddRangeAsync(entityList, cancellationToken);
        return entityList;
    }

    public virtual TEntity Update(TEntity entity)
    {
        _dbSet.Attach(entity);
        _context.Entry(entity).State = EntityState.Modified;
        return entity;
    }

    public virtual IEnumerable<TEntity> UpdateRange(IEnumerable<TEntity> entities)
    {
        var entityList = entities.ToList();
        _dbSet.UpdateRange(entityList);
        return entityList;
    }

    public virtual void Delete(TEntity entity)
    {
        // Soft delete is handled by DbContext
        _dbSet.Remove(entity);
    }

    public virtual void DeleteRange(IEnumerable<TEntity> entities)
    {
        _dbSet.RemoveRange(entities);
    }

    public virtual void HardDelete(TEntity entity)
    {
        _context.Entry(entity).State = EntityState.Deleted;
    }

    public virtual void HardDeleteRange(IEnumerable<TEntity> entities)
    {
        foreach (var entity in entities)
        {
            _context.Entry(entity).State = EntityState.Deleted;
        }
    }

    #endregion

    #region Utility Operations

    public virtual async Task<bool> ExistsAsync(Expression<Func<TEntity, bool>> predicate,
        CancellationToken cancellationToken = default)
    {
        return await _dbSet.AnyAsync(predicate, cancellationToken);
    }

    public virtual async Task<int> CountAsync(Expression<Func<TEntity, bool>>? predicate = null,
        CancellationToken cancellationToken = default)
    {
        return predicate == null
            ? await _dbSet.CountAsync(cancellationToken)
            : await _dbSet.CountAsync(predicate, cancellationToken);
    }

    public virtual async Task<TEntity?> RefreshAsync(TEntity entity, CancellationToken cancellationToken = default)
    {
        var entry = _context.Entry(entity);
        await entry.ReloadAsync(cancellationToken);
        return entity;
    }

    public virtual async Task<IEnumerable<TEntity>> RefreshRangeAsync(IEnumerable<TEntity> entities,
        CancellationToken cancellationToken = default)
    {
        var entityList = entities.ToList();
        var ids = entityList.Select(e => e.Id).ToList();

        var freshEntities = await _dbSet
            .Where(e => ids.Contains(e.Id))
            .ToListAsync(cancellationToken);

        return freshEntities;
    }

    public virtual IQueryable<TEntity> GetQueryable(bool trackChanges = false)
    {
        return trackChanges ? _dbSet : _dbSet.AsNoTracking();
    }

    public virtual async Task<IReadOnlyList<TEntity>> ExecuteRawSqlAsync(string sql,
        CancellationToken cancellationToken = default,
        params object[] parameters)
    {
        return await _dbSet
            .FromSqlRaw(sql, parameters)
            .ToListAsync(cancellationToken);
    }

    #endregion

    // Infrastructure.Persistence/Repositories/GenericRepository.cs (continued)

    #region Private Helper Methods

    private IQueryable<TEntity> ApplySpecification(ISpecification<TEntity> specification)
    {
        return SpecificationEvaluator<TEntity, TKey>.GetQuery(_dbSet.AsQueryable(), specification);
    }

    private static async Task<IPaginatedList<TEntity>> CreatePaginatedListAsync(
        IQueryable<TEntity> query,
        int pageIndex,
        int pageSize,
        CancellationToken cancellationToken)
    {
        var totalCount = await query.CountAsync(cancellationToken);
        var items = await query
            .Skip((pageIndex - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(cancellationToken);

        return new PaginatedList<TEntity>(items, pageIndex, pageSize, totalCount);
    }

    #endregion
}

public class PaginatedList<T> : IPaginatedList<T>
{
    public IReadOnlyList<T> Items { get; }
    public int PageIndex { get; }
    public int PageSize { get; }
    public int TotalCount { get; }
    public int TotalPages { get; }
    public bool HasPreviousPage => PageIndex > 1;
    public bool HasNextPage => PageIndex < TotalPages;

    public PaginatedList(IReadOnlyList<T> items, int pageIndex, int pageSize, int totalCount)
    {
        Items = items;
        PageIndex = pageIndex;
        PageSize = pageSize;
        TotalCount = totalCount;
        TotalPages = (int)Math.Ceiling(totalCount / (double)pageSize);
    }

    public static PaginatedList<T> Create(IReadOnlyList<T> items, int pageIndex, int pageSize, int totalCount)
    {
        return new PaginatedList<T>(items, pageIndex, pageSize, totalCount);
    }

    public static PaginatedList<T> Empty(int pageSize = 10)
    {
        return new PaginatedList<T>(Array.Empty<T>(), 1, pageSize, 0);
    }
}