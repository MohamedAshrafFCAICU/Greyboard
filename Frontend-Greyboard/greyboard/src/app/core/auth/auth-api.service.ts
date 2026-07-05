import { inject,Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';
import {
  ConfirmEmailRequest, ConfirmEmailResponse,
  RegisterRequest, RegisterResponse,
  LoginRequest, LoginResponse,
  RefreshTokenRequest, RefreshTokenResponse,
  ExternalLoginRequest, ExternalLoginResponse,
  LogoutRequest, LogoutResponse,
  ForgotPasswordRequest, ForgotPasswordResponse,
  ResetPasswordRequest, ResetPasswordResponse
} from './auth.model';

@Injectable({
  providedIn: 'root',
})
export class AuthApiService {

  private apiUrl = `${environment.apiUrl}/auth`;
  private readonly http = inject(HttpClient);

  register(registerRequest: RegisterRequest): Observable<RegisterResponse> {
    return this.http.post<RegisterResponse>(`${this.apiUrl}/register`, registerRequest);
  }

  confirmEmail(request: ConfirmEmailRequest): Observable<ConfirmEmailResponse> {
    return this.http.post<ConfirmEmailResponse>(`${this.apiUrl}/confirm-email`, request);
  }

  login(loginRequest: LoginRequest): Observable<LoginResponse> {
    return this.http.post<LoginResponse>(`${this.apiUrl}/login`, loginRequest);
  }

  refreshToken(refreshTokenRequest: RefreshTokenRequest): Observable<RefreshTokenResponse> {
    return this.http.post<RefreshTokenResponse>(`${this.apiUrl}/refresh-token`, refreshTokenRequest);
  }

  externalLogin(request: ExternalLoginRequest): Observable<ExternalLoginResponse> {
    return this.http.post<ExternalLoginResponse>(`${this.apiUrl}/login/external`, request);
  }

  logout(request: LogoutRequest): Observable<LogoutResponse> {
    return this.http.post<LogoutResponse>(`${this.apiUrl}/logout`, request);
  }

  forgotPassword(request: ForgotPasswordRequest): Observable<ForgotPasswordResponse> { 
    return this.http.post<ForgotPasswordResponse>(`${this.apiUrl}/forgot-password`, request);
  }

  resetPassword(request: ResetPasswordRequest): Observable<ResetPasswordResponse> {
    return this.http.post<ResetPasswordResponse>(`${this.apiUrl}/reset-password`, request);
  }

}
