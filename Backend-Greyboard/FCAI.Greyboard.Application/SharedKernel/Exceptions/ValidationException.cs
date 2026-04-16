// Application/SharedKernel/Exceptions/ValidationException.cs
using Greyboard.Application.Abstractions.SharedKernel.DTOs;

namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when validation fails
/// </summary>
public class ValidationException : ApplicationExceptionBase
{
    public IEnumerable<ValidationError> Errors { get; }

    public ValidationException()
        : base("One or more validation errors occurred.", "VALIDATION_FAILED")
    {
        Errors = [];
    }

    public ValidationException(string message)
        : base(message, "VALIDATION_FAILED")
    {
        Errors = [];
    }

    public ValidationException(IEnumerable<ValidationError> errors)
        : base("One or more validation errors occurred.", "VALIDATION_FAILED")
    {
        Errors = errors;
    }

    public ValidationException(string message, IEnumerable<ValidationError> errors)
        : base(message, "VALIDATION_FAILED")
    {
        Errors = errors;
    }

    public ValidationException(string field, string message)
        : base($"Validation failed for field '{field}': {message}", "VALIDATION_FAILED")
    {
        Errors = [new ValidationError(field, message)];
    }

    public ValidationException(IDictionary<string, string[]> failures)
        : base("One or more validation errors occurred.", "VALIDATION_FAILED")
    {
        Errors = failures
            .SelectMany(kvp => kvp.Value.Select(v => new ValidationError(kvp.Key, v)))
            .ToList();
    }

    public static ValidationException ForField(string field, string message)
        => new(field, message);

    public static ValidationException ForFields(params (string Field, string Message)[] errors)
        => new(errors.Select(e => new ValidationError(e.Field, e.Message)));
}