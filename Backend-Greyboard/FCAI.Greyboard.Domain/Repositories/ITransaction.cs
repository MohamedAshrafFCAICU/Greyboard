namespace FCAI.Greyboard.Domain.Repositories;


public interface ITransaction : IAsyncDisposable, IDisposable
{

    Guid TransactionId { get; }


    Task CommitAsync(CancellationToken cancellationToken = default);


    Task RollbackAsync(CancellationToken cancellationToken = default);
}