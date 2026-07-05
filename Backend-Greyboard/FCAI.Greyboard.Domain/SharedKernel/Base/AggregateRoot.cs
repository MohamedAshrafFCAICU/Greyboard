
namespace Greyboard.Domain.SharedKernel.Base;



public interface IAggregateRoot { }


public abstract class AggregateRoot<TKey> : Entity<TKey>, IAggregateRoot
    where TKey : IEquatable<TKey>
{

    public long Version { get; protected set; }


    protected void IncrementVersion() => Version++;
}


public abstract class AggregateRoot : AggregateRoot<int> { }


public abstract class GuidAggregateRoot : AggregateRoot<Guid>
{
    protected GuidAggregateRoot()
    {
        Id = Guid.NewGuid();
    }
}