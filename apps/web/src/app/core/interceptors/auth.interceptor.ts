import { inject } from '@angular/core';
import { HttpInterceptorFn, HttpErrorResponse, HttpHandlerFn, HttpRequest, HttpEvent } from '@angular/common/http';
import { BehaviorSubject, EMPTY, Observable, throwError } from 'rxjs';
import { catchError, filter, switchMap, take } from 'rxjs/operators';
import { AuthService } from '../auth/auth.service';
import { Router } from '@angular/router';

let isRefreshing = false;
// null = refresh in progress; non-empty string = new accessToken; '' = refresh failed
const refreshSubject = new BehaviorSubject<string | null>(null);

const SESSION_KEYS = ['accessToken', 'refreshToken', 'expiresAt', 'userFullName', 'email', 'role'] as const;

const PUBLIC_ROUTES = [
  '/auth/login',
  '/auth/register',
  '/auth/confirm-email',
  '/auth/resend-confirmation-email',
  '/auth/refresh-token',
  '/auth/forgot-password',
  '/auth/reset-password',
  '/auth/logout',
  '/auth/external-login',
  '/user/confirm-email-change',
];

const AUTH_PAGE_PREFIXES = [
  '/login',
  '/signup',
  '/forgot-password',
  '/reset-password',
  '/confirm-email',
  '/desktop-sso',
];

function isPublicRoute(url: string): boolean {
  return PUBLIC_ROUTES.some(route => url.includes(route));
}

function addToken(request: HttpRequest<unknown>, token: string | null): HttpRequest<unknown> {
  if (!token) return request;
  return request.clone({ setHeaders: { Authorization: `Bearer ${token}` } });
}

function clearSessionAndRedirect(router: Router): void {
  SESSION_KEYS.forEach(k => {
    localStorage.removeItem(k);
    sessionStorage.removeItem(k);
  });

  const currentUrl = router.url || '';
  const alreadyOnAuthPage = AUTH_PAGE_PREFIXES.some(prefix => currentUrl.startsWith(prefix));
  if (!alreadyOnAuthPage) {
    router.navigate(['/login']);
  }
}

function handle401(
  request: HttpRequest<unknown>,
  next: HttpHandlerFn,
  authService: AuthService,
  router: Router
): Observable<HttpEvent<unknown>> {
  if (!isRefreshing) {
    const refreshToken = (localStorage.getItem('refreshToken') ?? sessionStorage.getItem('refreshToken') ?? '').trim();

    // Never call /auth/refresh-token with an empty token (avoids 400 "Refresh token is required." error toasts)
    if (!refreshToken) {
      clearSessionAndRedirect(router);
      return EMPTY;
    }

    isRefreshing = true;
    refreshSubject.next(null);

    return authService.refreshToken({ refreshToken }).pipe(
      switchMap(response => {
        isRefreshing = false;
        const newToken = response?.data?.accessToken ?? '';
        if (!newToken) {
          refreshSubject.next('');
          clearSessionAndRedirect(router);
          return EMPTY;
        }
        refreshSubject.next(newToken);
        return next(addToken(request, newToken));
      }),
      catchError(() => {
        isRefreshing = false;
        refreshSubject.next('');
        clearSessionAndRedirect(router);
        return EMPTY;
      })
    );
  }

  return refreshSubject.pipe(
    filter(token => token !== null),
    take(1),
    switchMap(token => (token ? next(addToken(request, token)) : EMPTY))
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
