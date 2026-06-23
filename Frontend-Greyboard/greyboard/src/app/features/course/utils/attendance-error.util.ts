import { HttpErrorResponse } from '@angular/common/http';

/**
 * Maps an HTTP error response to a user-friendly, sanitized message.
 * Handles 400, 401, 403, 404, 500 and network errors.
 * Never exposes stack traces or internal server details.
 *
 * Requirements: 10.4, 1.6, 1.7, 2.6, 2.7, 2.8, 4.4, 4.5, 4.6, 5.4, 5.5, 6.4, 6.5, 8.4
 */
export function extractAttendanceError(err: unknown): string {
  if (!(err instanceof HttpErrorResponse)) {
    // Non-HTTP error (e.g., client-side JS error) – show generic message
    return 'An unexpected error occurred. Please try again.';
  }

  // Prefer the API's own message when it's a short, non-technical string
  const apiMessage: string | undefined = err.error?.message;
  const safeApiMessage =
    apiMessage && typeof apiMessage === 'string' && apiMessage.length < 300
      ? apiMessage
      : undefined;

  switch (err.status) {
    case 400:
      return safeApiMessage ?? 'The request was invalid. Please check your input and try again.';

    case 401:
      // The auth interceptor handles redirect; show a brief message in case
      // the component displays it before navigation completes.
      return 'Your session has expired. Redirecting to login…';

    case 403:
      return safeApiMessage ?? 'You do not have permission to perform this action.';

    case 404:
      return safeApiMessage ?? 'The requested resource was not found.';

    case 500:
      // Never expose server internals – always use a generic message
      return 'A server error occurred. Please try again later.';

    case 0:
      return 'Unable to reach the server. Please check your internet connection.';

    default:
      return safeApiMessage ?? 'An unexpected error occurred. Please try again.';
  }
}
