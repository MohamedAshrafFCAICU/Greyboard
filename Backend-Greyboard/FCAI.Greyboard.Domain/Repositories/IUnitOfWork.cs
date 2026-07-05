using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Repositories;


public interface IUnitOfWork : IAsyncDisposable, IDisposable
{

    IGenericRepository<TEntity, TKey> Repository<TEntity, TKey>()
        where TEntity : Entity<TKey>
        where TKey : IEquatable<TKey>;

    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);

    Task<ITransaction> BeginTransactionAsync(CancellationToken cancellationToken = default);

    Task CommitTransactionAsync(CancellationToken cancellationToken = default);

    Task RollbackTransactionAsync(CancellationToken cancellationToken = default);

    Task<TResult> ExecuteInTransactionAsync<TResult>(
        Func<CancellationToken, Task<TResult>> operation,
        CancellationToken cancellationToken = default);

    Task ExecuteInTransactionAsync(
        Func<CancellationToken, Task> operation,
        CancellationToken cancellationToken = default);

    bool HasActiveTransaction { get; }
}