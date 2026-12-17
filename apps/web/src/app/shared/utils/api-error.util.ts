import { HttpErrorResponse } from '@angular/common/http';

const TECHNICAL_ERROR_PATTERNS = [
  /exception/i,
  /stack\s*trace/i,
  /object reference not set/i,
  /null\s*reference/i,
  /entity\s*framework/i,
  /sql\s*(client|server|exception)/i,
  /\bIDX\d{4,}\b/,
  /at\s+(System|Microsoft|Greyboard|FCAI)\./,
  /\[object Object\]/,
];

function isSafeUserMessage(message: string | undefined): message is string {
  if (!message || typeof message !== 'string') return false;
  const trimmed = message.trim();
  if (!trimmed || trimmed.length >= 300) return false;
  return !TECHNICAL_ERROR_PATTERNS.some(pattern => pattern.test(trimmed));
}

function extractValidationMessages(errors: unknown): string | undefined {
  if (Array.isArray(errors)) {
    const msgs = errors
      .map(item => {
        if (typeof item === 'string') return item;
        if (item && typeof item === 'object' && 'message' in item && typeof (item as { message: unknown }).message === 'string') {
          return (item as { message: string }).message;
        }
        return '';
      })
      .filter(Boolean);
    return msgs.length > 0 ? msgs.join('; ') : undefined;
  }

  if (errors && typeof errors === 'object') {
    const msgs = Object.values(errors)
      .flat()
      .map(item => (typeof item === 'string' ? item : ''))
      .filter(Boolean);
    return msgs.length > 0 ? msgs.join('; ') : undefined;
  }

  return undefined;
}

export function extractApiError(err: unknown): string {
  if (!(err instanceof HttpErrorResponse)) {
    return 'An unexpected error occurred. Please try again.';
  }

  const apiMessage: string | undefined = typeof err.error?.message === 'string' ? err.error.message : undefined;

  let validationMsg: string | undefined;
  if ((err.status === 400 || err.status === 422) && err.error && typeof err.error === 'object') {
    validationMsg = extractValidationMessages(err.error.errors);
  }

  const safeApiMessage = isSafeUserMessage(apiMessage)
    ? apiMessage.trim()
    : (isSafeUserMessage(validationMsg) ? validationMsg.trim() : undefined);

  switch (err.status) {
    case 400:
      return safeApiMessage ?? 'The request was invalid. Please check your input and try again.';

    case 401:
      return 'Your session has expired. Please sign in again.';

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
      return 'The server encountered a temporary error. Please try again later.';

    case 504:
      return 'The request timed out. Please try again.';

    case 500:
      return 'An unexpected error occurred. Please try again later.';

    case 0:
      return 'Unable to reach the server. Please check your internet connection.';

    default:
      return 'An unexpected error occurred. Please try again.';
  }
}
