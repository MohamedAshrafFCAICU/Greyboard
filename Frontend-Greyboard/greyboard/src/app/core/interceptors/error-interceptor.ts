import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { throwError } from 'rxjs';
import { catchError } from 'rxjs/operators';

/**
 * Functional HTTP error interceptor.
 *
 * Handles:
 *  - 401 Unauthorized: the authInterceptor already handles token refresh and
 *    redirects to /login on failure, so here we only log it.
 *  - 403 Forbidden: log the access denial (components display user-facing message).
 *  - 404 Not Found: log the missing resource.
 *  - 500 Internal Server Error: log without exposing details to the user.
 *  - 0 / network error: log the connectivity issue.
 *
 * Requirements: 10.2, 10.3, 10.4
 */
export const errorInterceptor: HttpInterceptorFn = (request, next) => {
  const router = inject(Router);

  return next(request).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse) {
        switch (error.status) {
          case 401:
            // authInterceptor handles redirect; nothing more to do here.
            console.warn('[ErrorInterceptor] 401 Unauthorized:', request.url);
            break;

          case 403:
            // Components display "You do not have permission" via extractAttendanceError.
            console.warn('[ErrorInterceptor] 403 Forbidden:', request.url);
            break;

          case 404:
            console.warn('[ErrorInterceptor] 404 Not Found:', request.url);
            break;

          case 500:
            // Never propagate server internals – only log.
            console.error('[ErrorInterceptor] 500 Server Error:', request.url);
            break;

          case 0:
            console.error('[ErrorInterceptor] Network error – server unreachable');
            break;

          default:
            console.error(`[ErrorInterceptor] HTTP ${error.status}:`, request.url);
        }
      } else if (error instanceof ErrorEvent) {
        console.error('[ErrorInterceptor] Client-side error:', error.message);
      }

      // Re-throw so components / services can still handle the error.
      return throwError(() => error);
    })
  );
};
