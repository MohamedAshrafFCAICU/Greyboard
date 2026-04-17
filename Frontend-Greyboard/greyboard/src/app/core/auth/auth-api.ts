import { inject,Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';
import { confirmEmailRequest, confirmEmailResponse, registerRequest, registerResponse } from './auth.model';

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

}
