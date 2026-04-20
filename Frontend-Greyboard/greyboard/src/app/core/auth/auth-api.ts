import { inject,Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';
import {
  confirmEmailRequest, confirmEmailResponse,
  registerRequest, registerResponse,
  loginRequest, loginResponse,
  refreshTokenRequest, refreshTokenResponse,
  externalLoginRequest, externalLoginResponse,
  logoutRequest, logoutResponse,
  forgotPasswordRequest, forgotPasswordResponse,
  resetPasswordRequest, resetPasswordResponse
} from './auth.model';

@Injectable({
  providedIn: 'root',
})
export class AuthApi {

  private apiUrl = `${environment.apiUrl}/auth`;
  private readonly http = inject(HttpClient);

  register(registerRequest: registerRequest): Observable<registerResponse> {
    return this.http.post<registerResponse>(`${this.apiUrl}/register`, registerRequest);
  }

  confirmEmail(request: confirmEmailRequest): Observable<confirmEmailResponse> {
    return this.http.post<confirmEmailResponse>(`${this.apiUrl}/confirm-email`, request);
  }

  login(loginRequest: loginRequest): Observable<loginResponse> {
    return this.http.post<loginResponse>(`${this.apiUrl}/login`, loginRequest);
  }

  refreshToken(refreshTokenRequest: refreshTokenRequest): Observable<refreshTokenResponse> {
    return this.http.post<refreshTokenResponse>(`${this.apiUrl}/refresh-token`, refreshTokenRequest);
  }

  externalLogin(request: externalLoginRequest): Observable<externalLoginResponse> {
    return this.http.post<externalLoginResponse>(`${this.apiUrl}/login/external`, request);
  }

  logout(request: logoutRequest): Observable<logoutResponse> {
    return this.http.post<logoutResponse>(`${this.apiUrl}/logout`, request);
  }

  forgotPassword(request: forgotPasswordRequest): Observable<forgotPasswordResponse> { 
    return this.http.post<forgotPasswordResponse>(`${this.apiUrl}/forgot-password`, request);
  }

  resetPassword(request: resetPasswordRequest): Observable<resetPasswordResponse> {
    return this.http.post<resetPasswordResponse>(`${this.apiUrl}/reset-password`, request);
  }

}
