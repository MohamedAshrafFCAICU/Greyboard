import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { throwError } from 'rxjs';
import { catchError } from 'rxjs/operators';
import { NotificationService } from '../../shared/services/notification.service';

/**
 * Functional HTTP error interceptor.
 *
 * Handles:
 *  - 401 Unauthorized: authInterceptor handles token refresh/redirect.
 *  - 403 Forbidden: logged.
 *  - 404 Not Found: logged.
 *  - 500 Internal Server Error: logs and triggers error toast.
 *  - 0 / network error: logs and triggers connectivity error toast.
 * Also sanitizes error responses to strip server stack traces before propagation.
 */
export const errorInterceptor: HttpInterceptorFn = (request, next) => {
  const router = inject(Router);
  const notif = inject(NotificationService);

  return next(request).pipe(
    catchError((error: unknown) => {
      let sanitizedError = error;

      if (error instanceof HttpErrorResponse) {
        switch (error.status) {
          case 400: {
            // Extract the most useful validation message from the backend response body
            const body = error.error;
            const msg =
              (body && typeof body === 'object'
                ? body.message || body.title || (Array.isArray(body.errors) ? body.errors.join('; ') : null)
                : null)
              ?? 'The request was invalid. Please check your input and try again.';
            console.warn('[ErrorInterceptor] 400 Bad Request:', request.url, msg);
            notif.error(msg);
            break;
          }

          case 401:
            console.warn('[ErrorInterceptor] 401 Unauthorized:', request.url);
            break;

          case 403:
            console.warn('[ErrorInterceptor] 403 Forbidden:', request.url);
            break;

          case 404:
            console.warn('[ErrorInterceptor] 404 Not Found:', request.url);
            break;

          case 500:
            console.error('[ErrorInterceptor] 500 Server Error:', request.url);
            notif.error('A server error occurred. Please try again later.');
            break;

          case 0:
            console.error('[ErrorInterceptor] Network error – server unreachable');
            notif.error('Unable to reach the server. Please check your internet connection.');
            break;

          default:
            console.error(`[ErrorInterceptor] HTTP ${error.status}:`, request.url);
            notif.error(`An unexpected error occurred (HTTP ${error.status}). Please try again.`);
        }

        // Sanitize error body to prevent leaking stack traces or internal server details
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

      // Re-throw sanitized error so components / services can still handle it safely.
      return throwError(() => sanitizedError);
    })
  );
};

