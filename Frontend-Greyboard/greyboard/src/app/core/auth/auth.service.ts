import { inject, Injectable } from '@angular/core';
import { BehaviorSubject, Observable, throwError } from 'rxjs';
import { Router } from '@angular/router';
import { AuthApiService } from './auth-api.service';
import {
  ConfirmEmailResponse,
  RegisterRequest, RegisterResponse,
  LoginResponse, LoginRequest,
  RefreshTokenRequest, RefreshTokenResponse,
  AuthTokenData,
  ExternalLoginRequest, ExternalLoginResponse,
  ExternalProvider,
  LogoutRequest, LogoutResponse,
  ForgotPasswordRequest, ForgotPasswordResponse,
  ResetPasswordRequest, ResetPasswordResponse
} from './auth.model';
import { tap, catchError } from 'rxjs/operators';

@Injectable({
  providedIn: 'root',
})
export class AuthService {
  

  // CurrentUserSubject is a BehaviorSubject that holds the current user's AuthTokenData or null if not logged in
  private currentUserSubject = new BehaviorSubject<AuthTokenData | null>(null);
  
  // currentUser is an Observable that components can subscribe to in order to get updates on the current user
  public currentUser = this.currentUserSubject.asObservable();

  // isAuthenticatedSubject is a BehaviorSubject that holds a boolean indicating whether the user is authenticated or not
  private isAuthenticatedSubject = new BehaviorSubject<boolean>(false);
  
  // isAuthenticated is an Observable that components can subscribe to in order to get updates on the authentication status
  public isAuthenticated = this.isAuthenticatedSubject.asObservable();

  // Inject AuthApi for making API calls and Router for navigation
  private readonly authApi = inject(AuthApiService);
  private readonly router = inject(Router);

  private readonly SESSION_KEYS = ['accessToken', 'refreshToken', 'expiresAt', 'userFullName', 'email', 'role'] as const;

  constructor() {
    // Check localStorage first (remember me), then sessionStorage (session only)
    const storage = localStorage.getItem('accessToken') ? localStorage : sessionStorage;
    const accessToken  = storage.getItem('accessToken');
    const refreshToken = storage.getItem('refreshToken');
    const expiresAt    = storage.getItem('expiresAt');
    const userFullName = storage.getItem('userFullName');
    const email        = storage.getItem('email');
    const role         = storage.getItem('role');

    if (accessToken && refreshToken && expiresAt && userFullName && email && role) {
      this.currentUserSubject.next({ accessToken, refreshToken, expiresAt, userFullName, email, role });
      this.isAuthenticatedSubject.next(true);
    }
  }

  // register is a public method that takes a RegisterRequest and calls the AuthApi to create a new account
  public register(request: RegisterRequest): Observable<RegisterResponse> {
    return this.authApi.register(request);
  }

  // confirmEmail is a public method that takes a confirmation code and calls the AuthApi to confirm the user's email
  public confirmEmail(code: string): Observable<ConfirmEmailResponse> {
    return this.authApi.confirmEmail({ code });
  }

  // storeSession stores auth data in localStorage (rememberMe=true) or sessionStorage (rememberMe=false)
  private storeSession(data: AuthTokenData, rememberMe: boolean): void {
    const storage = rememberMe ? localStorage : sessionStorage;
    // Clear both storages first to avoid stale data in the other one
    this.SESSION_KEYS.forEach(key => { localStorage.removeItem(key); sessionStorage.removeItem(key); });
    storage.setItem('accessToken',  data.accessToken);
    storage.setItem('refreshToken', data.refreshToken);
    storage.setItem('expiresAt',    data.expiresAt);
    storage.setItem('userFullName', data.userFullName);
    storage.setItem('email',        data.email);
    storage.setItem('role',         data.role);
  }

  // login is a public method that takes a LoginRequest and calls the AuthApi to log in the user
  public login(request: LoginRequest, rememberMe = false): Observable<LoginResponse> {
    return this.authApi.login(request).pipe(
      tap(response => {
        if (response.success) {
          this.currentUserSubject.next(response.data);
          this.isAuthenticatedSubject.next(true);
          this.storeSession(response.data, rememberMe);
        }
      })
    );
  }

  // refreshToken preserves whichever storage was used at login
  public refreshToken(request: RefreshTokenRequest): Observable<RefreshTokenResponse> {
    const rememberMe = !!localStorage.getItem('accessToken');
    return this.authApi.refreshToken(request).pipe(
      tap(response => {
        if (response.success) {
          this.currentUserSubject.next(response.data);
          this.isAuthenticatedSubject.next(true);
          this.storeSession(response.data, rememberMe);
        }
      })
    );
  }

  private clearSession(): void {
    this.currentUserSubject.next(null);
    this.isAuthenticatedSubject.next(false);
    this.SESSION_KEYS.forEach(key => { localStorage.removeItem(key); sessionStorage.removeItem(key); });
    this.router.navigate(['/login']);
  }

  public logout(request: LogoutRequest): Observable<LogoutResponse>{
    return this.authApi.logout(request).pipe(
      tap(() => this.clearSession()),
      catchError(() => {
        this.clearSession();
        return throwError(() => new Error('Logout failed'));
      })
    );
  }

  public externalLogin(provider: ExternalProvider, token: string, rememberMe = false): Observable<ExternalLoginResponse> {
    const request: ExternalLoginRequest = { provider, token };
    return this.authApi.externalLogin(request).pipe(
      tap(response => {
        if (response.success) {
          const tokenData: AuthTokenData = {
            accessToken:  response.data.accessToken,
            refreshToken: response.data.refreshToken,
            expiresAt:    response.data.expiresAt,
            userFullName: response.data.userFullName,
            email:        response.data.email,
            role:         response.data.role,
          };
          this.currentUserSubject.next(tokenData);
          this.isAuthenticatedSubject.next(true);
          this.storeSession(tokenData, rememberMe);
        }
      })
    );
  }

  public forgotPassword(request: ForgotPasswordRequest): Observable<ForgotPasswordResponse> {
    return this.authApi.forgotPassword(request);
  }

  public resetPassword(request: ResetPasswordRequest): Observable<ResetPasswordResponse> {
    return this.authApi.resetPassword(request);
  }

}