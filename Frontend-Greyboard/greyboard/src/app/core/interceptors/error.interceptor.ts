import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { throwError } from 'rxjs';
import { catchError } from 'rxjs/operators';
import { NotificationService } from '../../shared/services/notification.service';
import { extractApiError } from '../../shared/utils/api-error.util';


export const errorInterceptor: HttpInterceptorFn = (request, next) => {
  const router = inject(Router);
  const notif = inject(NotificationService);

  return next(request).pipe(
    catchError((error: unknown) => {
      let sanitizedError = error;

      if (error instanceof HttpErrorResponse) {
        // Skip global notification for cases handled locally, like the Student ID prompt
        const body = error.error;
        const msg = (body && typeof body === 'object') ? body.message : null;
        const isStudentIdPrompt = error.status === 422 && msg && msg.toLowerCase().includes('student id');

        if (isStudentIdPrompt) {
          console.log('[ErrorInterceptor] 422 handled by page component:', msg);
        } else if (error.status !== 401 && error.status !== 403 && error.status !== 404) {
          // Show safe messages for all other error codes
          const safeMessage = extractApiError(error);
          notif.error(safeMessage);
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

