// Domain/SharedKernel/DomainEvents/IDomainEvent.cs
using MediatR;

namespace Greyboard.Domain.SharedKernel.DomainEvents;

/// <summary>
/// Marker interface for domain events that can be published through MediatR
/// </summary>
public interface IDomainEvent : INotification
{
    /// <summary>
    /// Unique identifier for the event instance
    /// </summary>
    Guid EventId { get; }

    /// <summary>
    /// UTC timestamp when the event occurred
    /// </summary>
    DateTime OccurredOn { get; }

    /// <summary>
    /// Type name of the event for logging and auditing
    /// </summary>
    string EventType { get; }
}

/// <summary>
/// Base implementation of domain event with common properties
/// </summary>
public abstract record DomainEventBase : IDomainEvent
{
    public Guid EventId { get; } = Guid.NewGuid();
    public DateTime OccurredOn { get; } = DateTime.UtcNow;
    public string EventType => GetType().Name;
}