import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { throwError } from 'rxjs';
import { catchError } from 'rxjs/operators';
import { NotificationService } from '../../shared/services/notification.service';
import { extractApiError } from '../../shared/utils/api-error.util';

const SILENT_ERROR_ROUTES = [
  '/auth/refresh-token',
  '/auth/logout',
];

const SILENT_INTERNAL_ERROR_PATTERNS = [
  /refresh\s*token/i,
  /security\s*token/i,
  /jwt/i,
  /bearer/i,
];

function shouldSuppressErrorToast(url: string, error: HttpErrorResponse, message: string): boolean {
  if (error.status === 401 || error.status === 403 || error.status === 404 || error.status === 499) {
    return true;
  }

  if (SILENT_ERROR_ROUTES.some(route => url.toLowerCase().includes(route))) {
    return true;
  }

  if (error.status === 422 && message.toLowerCase().includes('student id')) {
    return true;
  }

  if (SILENT_INTERNAL_ERROR_PATTERNS.some(pattern => pattern.test(message))) {
    return true;
  }

  return false;
}

export const errorInterceptor: HttpInterceptorFn = (request, next) => {
  const notif = inject(NotificationService);

  return next(request).pipe(
    catchError((error: unknown) => {
      let sanitizedError = error;

      if (error instanceof HttpErrorResponse) {
        const body = error.error;
        const rawMsg = (body && typeof body === 'object' && typeof body.message === 'string') ? body.message : '';
        const safeMessage = extractApiError(error);

        if (!shouldSuppressErrorToast(request.url, error, rawMsg || safeMessage)) {
          notif.error(safeMessage);
        }

        if (error.error && typeof error.error === 'object') {
          const sanitizedBody = { ...error.error };
          delete sanitizedBody['stackTrace'];
          delete sanitizedBody['details'];
          delete sanitizedBody['innerException'];
          delete sanitizedBody['exception'];

          sanitizedError = new HttpErrorResponse({
            error: sanitizedBody,
            headers: error.headers,
            status: error.status,
            statusText: error.statusText,
            url: error.url || undefined
          });
        }
      } else if (error instanceof ErrorEvent) {
        console.error('[ErrorInterceptor] Client-side error:', error.message);
      }

      return throwError(() => sanitizedError);
    })
  );
};
