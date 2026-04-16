// Domain/SharedKernel/Base/Entity.cs
using Greyboard.Domain.SharedKernel.DomainEvents;

namespace Greyboard.Domain.SharedKernel.Base;

/// <summary>
/// Base entity class that provides common properties and domain event support
/// </summary>
/// <typeparam name="TKey">Type of the entity's primary key</typeparam>
public abstract class Entity<TKey> : IEquatable<Entity<TKey>>
    where TKey : IEquatable<TKey>
{
    private readonly List<IDomainEvent> _domainEvents = [];

    /// <summary>
    /// Primary key identifier
    /// </summary>
    public TKey Id { get; protected set; } = default!;

    /// <summary>
    /// Username or identifier of the user who created this entity
    /// </summary>
    public string CreatedBy { get; set; } = string.Empty;

    /// <summary>
    /// UTC timestamp when the entity was created
    /// </summary>
    public DateTime CreatedOn { get; set; }

    /// <summary>
    /// Username or identifier of the user who last modified this entity
    /// </summary>
    public string? LastModifiedBy { get; set; }

    /// <summary>
    /// UTC timestamp when the entity was last modified
    /// </summary>
    public DateTime? LastModifiedOn { get; set; }

    /// <summary>
    /// Soft delete flag - true if entity is logically deleted
    /// </summary>
    public bool IsDeleted { get; set; }

    /// <summary>
    /// UTC timestamp when the entity was deleted (soft delete)
    /// </summary>
    public DateTime? DeletedOn { get; set; }

    /// <summary>
    /// Username or identifier of the user who deleted this entity
    /// </summary>
    public string? DeletedBy { get; set; }

    /// <summary>
    /// Row version for optimistic concurrency control
    /// </summary>
    public byte[]? RowVersion { get; set; }

    /// <summary>
    /// Gets the collection of domain events raised by this entity
    /// </summary>
    public IReadOnlyCollection<IDomainEvent> DomainEvents => _domainEvents.AsReadOnly();

    /// <summary>
    /// Raises a domain event to be dispatched after the entity is persisted
    /// </summary>
    /// <param name="domainEvent">The domain event to raise</param>
    protected void RaiseDomainEvent(IDomainEvent domainEvent)
    {
        ArgumentNullException.ThrowIfNull(domainEvent);
        _domainEvents.Add(domainEvent);
    }

    /// <summary>
    /// Gets and clears all domain events (typically called after publishing)
    /// </summary>
    public IReadOnlyCollection<IDomainEvent> GetDomainEventsAndClear()
    {
        var events = _domainEvents.ToList().AsReadOnly();
        _domainEvents.Clear();
        return events;
    }

    /// <summary>
    /// Gets all domain events without clearing
    /// </summary>
    public IReadOnlyCollection<IDomainEvent> GetDomainEvents() => _domainEvents.AsReadOnly();

    /// <summary>
    /// Clears all pending domain events
    /// </summary>
    public void ClearDomainEvents() => _domainEvents.Clear();

    /// <summary>
    /// Removes a specific domain event
    /// </summary>
    public void RemoveDomainEvent(IDomainEvent domainEvent) => _domainEvents.Remove(domainEvent);

    /// <summary>
    /// Marks the entity as deleted (soft delete)
    /// </summary>
    public virtual void MarkAsDeleted(string deletedBy)
    {
        IsDeleted = true;
        DeletedOn = DateTime.UtcNow;
        DeletedBy = deletedBy;
    }

    /// <summary>
    /// Restores a soft-deleted entity
    /// </summary>
    public virtual void Restore()
    {
        IsDeleted = false;
        DeletedOn = null;
        DeletedBy = null;
    }

    #region Equality

    public bool Equals(Entity<TKey>? other)
    {
        if (other is null) return false;
        if (ReferenceEquals(this, other)) return true;
        if (GetType() != other.GetType()) return false;

        // If both have default IDs, they're different unless same reference
        if (EqualityComparer<TKey>.Default.Equals(Id, default) ||
            EqualityComparer<TKey>.Default.Equals(other.Id, default))
            return false;

        return EqualityComparer<TKey>.Default.Equals(Id, other.Id);
    }

    public override bool Equals(object? obj) => Equals(obj as Entity<TKey>);

    public override int GetHashCode() =>
        EqualityComparer<TKey>.Default.Equals(Id, default)
            ? base.GetHashCode()
            : HashCode.Combine(GetType(), Id);

    public static bool operator ==(Entity<TKey>? left, Entity<TKey>? right) =>
        left is null ? right is null : left.Equals(right);

    public static bool operator !=(Entity<TKey>? left, Entity<TKey>? right) =>
        !(left == right);

    #endregion
}

/// <summary>
/// Entity with integer primary key (convenience class)
/// </summary>
public abstract class Entity : Entity<int> { }

/// <summary>
/// Entity with Guid primary key (convenience class)
/// </summary>
public abstract class GuidEntity : Entity<Guid>
{
    protected GuidEntity()
    {
        Id = Guid.NewGuid();
    }
}