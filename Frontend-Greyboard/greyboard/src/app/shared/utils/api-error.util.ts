import { HttpErrorResponse } from '@angular/common/http';

/**
 * Maps an HTTP error response to a user-friendly, sanitized message.
 * Handles validation, business rules, conflict, unauthorized, not found, server, and network errors.
 * Never exposes stack traces or internal server details.
 */
export function extractApiError(err: unknown): string {
  if (!(err instanceof HttpErrorResponse)) {
    return 'An unexpected error occurred. Please try again.';
  }

  const apiMessage: string | undefined = err.error?.message;
  
  // Extract validation errors if present
  let validationMsg: string | undefined;
  if (err.status === 400 && err.error && typeof err.error === 'object') {
    const errors = err.error.errors;
    if (Array.isArray(errors)) {
      validationMsg = errors.join('; ');
    } else if (errors && typeof errors === 'object') {
      validationMsg = Object.values(errors).flat().join('; ');
    }
  }

  const safeApiMessage =
    apiMessage && typeof apiMessage === 'string' && apiMessage.length < 300
      ? apiMessage
      : (validationMsg || undefined);

  switch (err.status) {
    case 400:
      return safeApiMessage ?? 'The request was invalid. Please check your input and try again.';

    case 401:
      return safeApiMessage ?? 'Your session has expired. Redirecting to login…';

    case 403:
      return safeApiMessage ?? 'You do not have permission to perform this action.';

    case 404:
      return safeApiMessage ?? 'The requested resource was not found.';

    case 409:
      return safeApiMessage ?? 'A conflict occurred. Please try again.';

    case 422:
      return safeApiMessage ?? 'The request could not be processed.';

    case 499:
      return 'The request was cancelled.';

    case 501:
      return 'This feature is not yet implemented.';

    case 502:
      return safeApiMessage ?? 'The server encountered a temporary error and could not complete your request. Please try again later.';

    case 504:
      return 'The request timed out.';

    case 500:
      return 'An unexpected error occurred. Please try again later.';

    case 0:
      return 'Unable to reach the server. Please check your internet connection.';

    default:
      return 'An unexpected error occurred. Please try again.';
  }
}
