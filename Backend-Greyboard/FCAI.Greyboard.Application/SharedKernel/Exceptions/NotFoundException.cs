// Application/SharedKernel/Exceptions/NotFoundException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when a requested resource is not found
/// </summary>
public class NotFoundException : ApplicationExceptionBase
{
    public string? ResourceType { get; }
    public object? ResourceId { get; }

    public NotFoundException(string message)
        : base(message, "RESOURCE_NOT_FOUND") { }

    public NotFoundException(string resourceType, object resourceId)
        : base($"{resourceType} with id '{resourceId}' was not found.", "RESOURCE_NOT_FOUND")
    {
        ResourceType = resourceType;
        ResourceId = resourceId;
    }

    public NotFoundException(string resourceType, object resourceId, string message)
        : base(message, "RESOURCE_NOT_FOUND")
    {
        ResourceType = resourceType;
        ResourceId = resourceId;
    }

    public NotFoundException(string message, Exception innerException)
        : base(message, "RESOURCE_NOT_FOUND", innerException) { }

    public static NotFoundException ForEntity<TEntity>(object id)
        => new(typeof(TEntity).Name, id);

    public static NotFoundException ForEntity(string entityName, object id)
        => new(entityName, id);

    public static NotFoundException ForCriteria(string entityName, string criteria)
        => new($"{entityName} matching criteria '{criteria}' was not found.");
}