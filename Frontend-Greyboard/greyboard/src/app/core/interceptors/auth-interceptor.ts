import { Injectable, inject } from '@angular/core';
import {
  HttpRequest, HttpHandler, HttpEvent,
  HttpInterceptor, HttpErrorResponse
} from '@angular/common/http';
import { BehaviorSubject, Observable, throwError } from 'rxjs';
import { catchError, filter, switchMap, take } from 'rxjs/operators';
import { AuthService } from '../auth/auth-service';

@Injectable()
export class AuthInterceptor implements HttpInterceptor {

  // Inject AuthService to access authentication state and perform token refresh
  private readonly authService = inject(AuthService);
  
  // isRefreshing indicates whether a token refresh is currently in progress
  private isRefreshing = false;
  
  // refreshSubject is a BehaviorSubject that will emit the new access token once it's available after a refresh token request
  private refreshSubject = new BehaviorSubject<string | null>(null);  

  // intercept is the main method of the interceptor that will be called for every HTTP request
  intercept(request: HttpRequest<unknown>, next: HttpHandler): Observable<HttpEvent<unknown>> {
    
    // If the request is to a public route (like login or register), we don't add the token
    if (this.isPublicRoute(request.url)) {
      return next.handle(request);
    }

    // For protected routes, we attempt to add the access token to the Authorization header
    const token = localStorage.getItem('accessToken') ?? sessionStorage.getItem('accessToken');
    // We then handle the request and catch any 401 errors to attempt a token refresh
    return next.handle(this.addToken(request, token)).pipe(
      // ADD - catch 401 and attempt refresh
      catchError(error => {
        if (error instanceof HttpErrorResponse && error.status === 401) {
          return this.handle401(request, next);
        }
        return throwError(() => error);
      })
    );
  }

  // handle401 is a helper method that handles 401 Unauthorized errors by attempting to refresh the access token using the refresh token
  private handle401(request: HttpRequest<unknown>, next: HttpHandler): Observable<HttpEvent<unknown>> {
    // If we're not already refreshing, we start the refresh process
    if (!this.isRefreshing) {
      this.isRefreshing = true;
      this.refreshSubject.next(null);
      const refreshToken = localStorage.getItem('refreshToken') ?? sessionStorage.getItem('refreshToken');

      // Call the AuthService to refresh the token. If successful, we update the access token and retry the original request. 
      // If it fails, we log out the user.
      return this.authService.refreshToken({ refreshToken: refreshToken! }).pipe(
        switchMap(response => {
          this.isRefreshing = false;
          this.refreshSubject.next(response.data.accessToken);
          return next.handle(this.addToken(request, response.data.accessToken));
        }),
        catchError(err => {
          this.isRefreshing = false;
          this.authService.logout();
          return throwError(() => err);
        })
      );
    }

    // Queue concurrent requests until refresh completes
    return this.refreshSubject.pipe(
      filter(token => token !== null),
      take(1),
      switchMap(token => next.handle(this.addToken(request, token)))
    );
  }

  // helper to add the Authorization header with the Bearer token
  private addToken(request: HttpRequest<unknown>, token: string | null): HttpRequest<unknown> {
    if (!token) return request;
    return request.clone({
      setHeaders: { Authorization: `Bearer ${token}` }
    });
  }

  // helper to identify public routes that don't require auth
  private isPublicRoute(url: string): boolean {
    return url.includes('/auth/login') ||
      url.includes('/auth/register') ||
      url.includes('/auth/confirm-email') ||
      url.includes('/auth/refresh-token'); 
  }
}