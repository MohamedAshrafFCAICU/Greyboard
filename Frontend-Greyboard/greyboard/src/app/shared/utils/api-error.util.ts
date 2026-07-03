import { HttpErrorResponse } from '@angular/common/http';

/**
 * Maps an HTTP error response to a user-friendly, sanitized message.
 * Handles 400, 401, 403, 404, 500 and network errors.
 * Never exposes stack traces or internal server details.
 */
export function extractApiError(err: unknown): string {
  if (!(err instanceof HttpErrorResponse)) {
    return 'An unexpected error occurred. Please try again.';
  }

  const apiMessage: string | undefined = err.error?.message;
  const safeApiMessage =
    apiMessage && typeof apiMessage === 'string' && apiMessage.length < 300
      ? apiMessage
      : undefined;

  switch (err.status) {
    case 400:
      return safeApiMessage ?? 'The request was invalid. Please check your input and try again.';

    case 401:
      return 'Your session has expired. Redirecting to login…';

    case 403:
      return safeApiMessage ?? 'You do not have permission to perform this action.';

    case 404:
      return safeApiMessage ?? 'The requested resource was not found.';

    case 500:
      return 'A server error occurred. Please try again later.';

    case 0:
      return 'Unable to reach the server. Please check your internet connection.';

    default:
      return safeApiMessage ?? 'An unexpected error occurred. Please try again.';
  }
}
