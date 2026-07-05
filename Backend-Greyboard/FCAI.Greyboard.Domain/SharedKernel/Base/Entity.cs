
using Greyboard.Domain.SharedKernel.DomainEvents;

namespace Greyboard.Domain.SharedKernel.Base;


public abstract class Entity<TKey> : IEquatable<Entity<TKey>>
    where TKey : IEquatable<TKey>
{
    private readonly List<IDomainEvent> _domainEvents = [];


    public TKey Id { get; protected set; } = default!;


    public string CreatedBy { get; set; } = string.Empty;


    public DateTime CreatedOn { get; set; }


    public string? LastModifiedBy { get; set; }

    public DateTime? LastModifiedOn { get; set; }


    public bool IsDeleted { get; set; }


    public DateTime? DeletedOn { get; set; }


    public string? DeletedBy { get; set; }

    public byte[]? RowVersion { get; set; }

    public IReadOnlyCollection<IDomainEvent> DomainEvents => _domainEvents.AsReadOnly();

    protected void RaiseDomainEvent(IDomainEvent domainEvent)
    {
        ArgumentNullException.ThrowIfNull(domainEvent);
        _domainEvents.Add(domainEvent);
    }

    public IReadOnlyCollection<IDomainEvent> GetDomainEventsAndClear()
    {
        var events = _domainEvents.ToList().AsReadOnly();
        _domainEvents.Clear();
        return events;
    }

    public IReadOnlyCollection<IDomainEvent> GetDomainEvents() => _domainEvents.AsReadOnly();
    public void ClearDomainEvents() => _domainEvents.Clear();
    public void RemoveDomainEvent(IDomainEvent domainEvent) => _domainEvents.Remove(domainEvent);

    public virtual void MarkAsDeleted(string deletedBy)
    {
        IsDeleted = true;
        DeletedOn = DateTime.UtcNow;
        DeletedBy = deletedBy;
    }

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


public abstract class Entity : Entity<int> { }

public abstract class GuidEntity : Entity<Guid>
{
    protected GuidEntity()
    {
        Id = Guid.NewGuid();
    }
}