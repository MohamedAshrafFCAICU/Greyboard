
using FCAI.Greyboard.Domain.Repositories;
using Microsoft.EntityFrameworkCore.Storage;

namespace Greyboard.Infrastructure.Persistence.UnitOfWork;


public class TransactionWrapper : ITransaction
{
    private readonly IDbContextTransaction _transaction;
    private bool _disposed;

    public TransactionWrapper(IDbContextTransaction transaction)
    {
        _transaction = transaction;
        TransactionId = Guid.NewGuid();
    }

    public Guid TransactionId { get; }

    public async Task CommitAsync(CancellationToken cancellationToken = default)
    {
        await _transaction.CommitAsync(cancellationToken);
    }

    public async Task RollbackAsync(CancellationToken cancellationToken = default)
    {
        await _transaction.RollbackAsync(cancellationToken);
    }

    public void Dispose()
    {
        if (!_disposed)
        {
            _transaction.Dispose();
            _disposed = true;
        }
    }

    public async ValueTask DisposeAsync()
    {
        if (!_disposed)
        {
            await _transaction.DisposeAsync();
            _disposed = true;
        }
    }
}