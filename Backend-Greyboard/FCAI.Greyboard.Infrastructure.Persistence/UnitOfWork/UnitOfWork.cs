// Infrastructure.Persistence/UnitOfWork/UnitOfWork.cs
using System.Collections.Concurrent;
using Greyboard.Domain.SharedKernel.Base;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Repositories;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.Persistence.UnitOfWork;

/// <summary>
/// Unit of Work implementation for managing database transactions
/// </summary>
public class UnitOfWork : IUnitOfWork
{
    private readonly ApplicationDbContext _context;
    private readonly ILogger<UnitOfWork> _logger;
    private readonly ConcurrentDictionary<string, object> _repositories;
    private IDbContextTransaction? _currentTransaction;
    private ITransaction? _currentTransactionWrapper;
    private bool _disposed;

    public UnitOfWork(ApplicationDbContext context, ILogger<UnitOfWork> logger)
    {
        _context = context;
        _logger = logger;
        _repositories = new ConcurrentDictionary<string, object>();
    }

    public bool HasActiveTransaction => _currentTransaction != null;

    public IGenericRepository<TEntity, TKey> Repository<TEntity, TKey>()
        where TEntity : Entity<TKey>
        where TKey : IEquatable<TKey>
    {
        var typeName = typeof(TEntity).Name;

        return (IGenericRepository<TEntity, TKey>)_repositories.GetOrAdd(typeName, _ =>
        {
            var repositoryType = typeof(GenericRepository<,>).MakeGenericType(typeof(TEntity), typeof(TKey));
            var repository = Activator.CreateInstance(repositoryType, _context);
            return repository ?? throw new InvalidOperationException($"Could not create repository for {typeName}");
        });
    }

    public async Task<int> SaveChangesAsync(CancellationToken cancellationToken = default)
    {
        try
        {
            return await _context.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateConcurrencyException ex)
        {
            _logger.LogError(ex, "Concurrency conflict occurred during SaveChanges");
            throw;
        }
        catch (DbUpdateException ex)
        {
            _logger.LogError(ex, "Database update error occurred during SaveChanges");
            throw;
        }
    }

    public async Task<ITransaction> BeginTransactionAsync(CancellationToken cancellationToken = default)
    {
        if (_currentTransaction != null)
        {
            _logger.LogWarning("A transaction is already in progress");
            return _currentTransactionWrapper!;
        }

        _currentTransaction = await _context.Database.BeginTransactionAsync(cancellationToken);
        _currentTransactionWrapper = new TransactionWrapper(_currentTransaction);

        _logger.LogDebug("Database transaction started with ID: {TransactionId}", _currentTransactionWrapper.TransactionId);

        return _currentTransactionWrapper;
    }

    public async Task CommitTransactionAsync(CancellationToken cancellationToken = default)
    {
        if (_currentTransaction == null)
        {
            _logger.LogWarning("No active transaction to commit");
            return;
        }

        try
        {
            await _context.SaveChangesAsync(cancellationToken);
            await _currentTransaction.CommitAsync(cancellationToken);
            _logger.LogDebug("Database transaction committed");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error committing transaction, rolling back");
            await RollbackTransactionAsync(cancellationToken);
            throw;
        }
        finally
        {
            await DisposeTransactionAsync();
        }
    }

    public async Task RollbackTransactionAsync(CancellationToken cancellationToken = default)
    {
        if (_currentTransaction == null)
        {
            _logger.LogWarning("No active transaction to rollback");
            return;
        }

        try
        {
            await _currentTransaction.RollbackAsync(cancellationToken);
            _logger.LogDebug("Database transaction rolled back");
        }
        finally
        {
            await DisposeTransactionAsync();
        }
    }

    public async Task<TResult> ExecuteInTransactionAsync<TResult>(
        Func<CancellationToken, Task<TResult>> operation,
        CancellationToken cancellationToken = default)
    {
        var strategy = _context.Database.CreateExecutionStrategy();

        return await strategy.ExecuteAsync(async (ct) =>
        {
            await using var transaction = await BeginTransactionAsync(ct);

            try
            {
                var result = await operation(ct);
                await CommitTransactionAsync(ct);
                return result;
            }
            catch
            {
                await RollbackTransactionAsync(ct);
                throw;
            }
        }, cancellationToken);
    }

    public async Task ExecuteInTransactionAsync(
        Func<CancellationToken, Task> operation,
        CancellationToken cancellationToken = default)
    {
        var strategy = _context.Database.CreateExecutionStrategy();

        await strategy.ExecuteAsync(async (ct) =>
        {
            await using var transaction = await BeginTransactionAsync(ct);

            try
            {
                await operation(ct);
                await CommitTransactionAsync(ct);
            }
            catch
            {
                await RollbackTransactionAsync(ct);
                throw;
            }
        }, cancellationToken);
    }

    private async Task DisposeTransactionAsync()
    {
        if (_currentTransaction != null)
        {
            await _currentTransaction.DisposeAsync();
            _currentTransaction = null;
            _currentTransactionWrapper = null;
        }
    }

    public void Dispose()
    {
        Dispose(true);
        GC.SuppressFinalize(this);
    }

    public async ValueTask DisposeAsync()
    {
        await DisposeAsyncCore();
        Dispose(false);
        GC.SuppressFinalize(this);
    }

    protected virtual void Dispose(bool disposing)
    {
        if (!_disposed && disposing)
        {
            _currentTransaction?.Dispose();
            _context.Dispose();
            _repositories.Clear();
        }
        _disposed = true;
    }

    protected virtual async ValueTask DisposeAsyncCore()
    {
        if (_currentTransaction != null)
        {
            await _currentTransaction.DisposeAsync();
        }

        await _context.DisposeAsync();
        _repositories.Clear();
    }
}