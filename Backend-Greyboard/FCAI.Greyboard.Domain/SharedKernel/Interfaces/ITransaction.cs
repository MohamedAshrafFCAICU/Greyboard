// Domain/SharedKernel/Interfaces/ITransaction.cs
namespace Greyboard.Domain.SharedKernel.Interfaces;

/// <summary>
/// Abstraction for database transactions (avoids EF Core dependency in Domain)
/// </summary>
public interface ITransaction : IAsyncDisposable, IDisposable
{
    /// <summary>
    /// Transaction identifier
    /// </summary>
    Guid TransactionId { get; }

    /// <summary>
    /// Commits the transaction
    /// </summary>
    Task CommitAsync(CancellationToken cancellationToken = default);

    /// <summary>
    /// Rolls back the transaction
    /// </summary>
    Task RollbackAsync(CancellationToken cancellationToken = default);
}