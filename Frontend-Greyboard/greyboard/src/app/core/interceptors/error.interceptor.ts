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
        const body = error.error;
        const msg = (body && typeof body === 'object') ? body.message : null;
        const isStudentIdPrompt = error.status === 422 && msg && msg.toLowerCase().includes('student id');

        if (isStudentIdPrompt) {
          console.log('[ErrorInterceptor] 422 handled by page component:', msg);
        } else if (error.status !== 401 && error.status !== 403 && error.status !== 404) {
          const safeMessage = extractApiError(error);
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

