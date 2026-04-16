// Application/SharedKernel/Exceptions/UnauthorizedException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when user is not authenticated
/// </summary>
public class UnauthorizedException : ApplicationExceptionBase
{
    public string? Scheme { get; }

    public UnauthorizedException()
        : base("Authentication is required to access this resource.", "UNAUTHORIZED") { }

    public UnauthorizedException(string message)
        : base(message, "UNAUTHORIZED") { }

    public UnauthorizedException(string message, string scheme)
        : base(message, "UNAUTHORIZED")
    {
        Scheme = scheme;
    }

    public UnauthorizedException(string message, Exception innerException)
        : base(message, "UNAUTHORIZED", innerException) { }

    public static UnauthorizedException InvalidCredentials()
        => new("Invalid username or password.", "INVALID_CREDENTIALS");

    public static UnauthorizedException TokenExpired()
        => new("Authentication token has expired.", "TOKEN_EXPIRED");

    public static UnauthorizedException InvalidToken()
        => new("Authentication token is invalid.", "INVALID_TOKEN");

    public static UnauthorizedException SessionExpired()
        => new("Your session has expired. Please log in again.", "SESSION_EXPIRED");
}