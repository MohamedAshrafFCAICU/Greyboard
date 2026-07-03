import { inject } from '@angular/core';
import { HttpInterceptorFn, HttpErrorResponse, HttpHandlerFn, HttpRequest, HttpEvent } from '@angular/common/http';
import { BehaviorSubject, Observable, throwError } from 'rxjs';
import { catchError, filter, switchMap, take } from 'rxjs/operators';
import { AuthService } from '../auth/auth.service';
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
  authService: AuthService,
  router: Router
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
        router.navigate(['/login']);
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
  const router = inject(Router);
  const token = localStorage.getItem('accessToken') ?? sessionStorage.getItem('accessToken');
  const role = localStorage.getItem('role') ?? sessionStorage.getItem('role');

  if (role === 'Admin') {
    // Admin is only allowed to access public routes, admin routes (/admin), and user profile routes
    const isAdminRoute = request.url.includes('/admin') || request.url.includes('/admin/');
    const isProfileRoute = [
      '/user/profile',
      '/user/profile/picture',
      '/user/change-password',
      '/user/change-email',
      '/user/complete-profile'
    ].some(endpoint => request.url.includes(endpoint));

    if (!isAdminRoute && !isProfileRoute) {
      return throwError(() => new HttpErrorResponse({
        status: 403,
        statusText: 'Forbidden',
        url: request.url,
        error: { message: 'Admins are restricted from accessing non-admin endpoints.' }
      }));
    }
  }

  return next(addToken(request, token)).pipe(
    catchError(error => {
      if (error instanceof HttpErrorResponse && error.status === 401) {
        return handle401(request, next, authService, router);
      }
      return throwError(() => error);
    })
  );
};
