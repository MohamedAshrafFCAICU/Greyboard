namespace Greyboard.Application.SharedKernel.Exceptions;

public class TooManyRequestsException : ApplicationExceptionBase
{
    public int? RetryAfterSeconds { get; }

    public TooManyRequestsException(string message, int? retryAfterSeconds = null)
        : base(
            message,
            "TOO_MANY_REQUESTS",
            retryAfterSeconds.HasValue
                ? new Dictionary<string, object> { ["retryAfterSeconds"] = retryAfterSeconds.Value }
                : null)
    {
        RetryAfterSeconds = retryAfterSeconds;
    }
}
