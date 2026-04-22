import { inject } from '@angular/core';
import { HttpInterceptorFn, HttpErrorResponse, HttpHandlerFn, HttpRequest, HttpEvent } from '@angular/common/http';
import { BehaviorSubject, Observable, throwError } from 'rxjs';
import { catchError, filter, switchMap, take } from 'rxjs/operators';
import { AuthService } from '../auth/auth-service';
import { Router } from '@angular/router';

// State shared across calls (module-level, not instance-level)
let isRefreshing = false;
const refreshSubject = new BehaviorSubject<string | null>(null);

const PUBLIC_ROUTES = [
  '/auth/login',
  '/auth/register',
  '/auth/confirm-email',
  '/auth/refresh-token',
  '/auth/forgot-password',
  '/auth/reset-password',
  '/auth/logout',
  '/user/confirm-email-change',
];

function isPublicRoute(url: string): boolean {
  return PUBLIC_ROUTES.some(route => url.includes(route));
}

function addToken(request: HttpRequest<unknown>, token: string | null): HttpRequest<unknown> {
  if (!token) return request;
  return request.clone({ setHeaders: { Authorization: `Bearer ${token}` } });
}

function handle401(
  request: HttpRequest<unknown>,
  next: HttpHandlerFn,
  authService: AuthService
): Observable<HttpEvent<unknown>> {
  if (!isRefreshing) {
    isRefreshing = true;
    refreshSubject.next(null);

    const refreshToken = localStorage.getItem('refreshToken') ?? sessionStorage.getItem('refreshToken') ?? '';

    return authService.refreshToken({ refreshToken }).pipe(
      switchMap(response => {
        isRefreshing = false;
        refreshSubject.next(response.data.accessToken);
        return next(addToken(request, response.data.accessToken));
      }),
      catchError(err => {
        isRefreshing = false;
        // Clear storage and redirect without calling logout API to avoid loop
        ['accessToken', 'refreshToken', 'expiresAt', 'userFullName', 'email', 'role'].forEach(k => {
          localStorage.removeItem(k);
          sessionStorage.removeItem(k);
        });
        inject(Router).navigate(['/login']);
        return throwError(() => err);
      })
    );
  }

  // Queue concurrent requests until refresh completes
  return refreshSubject.pipe(
    filter(token => token !== null),
    take(1),
    switchMap(token => next(addToken(request, token)))
  );
}

export const authInterceptor: HttpInterceptorFn = (request, next) => {
  if (isPublicRoute(request.url)) {
    return next(request);
  }

  const authService = inject(AuthService);
  const token = localStorage.getItem('accessToken') ?? sessionStorage.getItem('accessToken');

  return next(addToken(request, token)).pipe(
    catchError(error => {
      if (error instanceof HttpErrorResponse && error.status === 401) {
        return handle401(request, next, authService);
      }
      return throwError(() => error);
    })
  );
};
