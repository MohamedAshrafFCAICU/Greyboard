// Domain/SharedKernel/Base/AggregateRoot.cs
namespace Greyboard.Domain.SharedKernel.Base;

/// <summary>
/// Marker interface for aggregate roots
/// </summary>
public interface IAggregateRoot { }

/// <summary>
/// Base class for aggregate roots with domain event support
/// </summary>
/// <typeparam name="TKey">Type of the entity's primary key</typeparam>
public abstract class AggregateRoot<TKey> : Entity<TKey>, IAggregateRoot
    where TKey : IEquatable<TKey>
{
    /// <summary>
    /// Version number for aggregate versioning (event sourcing support)
    /// </summary>
    public long Version { get; protected set; }

    /// <summary>
    /// Increments the aggregate version
    /// </summary>
    protected void IncrementVersion() => Version++;
}

/// <summary>
/// Aggregate root with integer primary key
/// </summary>
public abstract class AggregateRoot : AggregateRoot<int> { }

/// <summary>
/// Aggregate root with Guid primary key
/// </summary>
public abstract class GuidAggregateRoot : AggregateRoot<Guid>
{
    protected GuidAggregateRoot()
    {
        Id = Guid.NewGuid();
    }
}