import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';

import {
  ChangeEmailRequest,
  ChangeEmailResponse,
  ChangePasswordRequest,
  ChangePasswordResponse,
  CompleteProfileRequest,
  CompleteProfileResponse,
  ConfirmEmailChangeRequest,
  ConfirmEmailChangeResponse,
  DeleteProfilePictureResponse,
  UpdateProfilePictureResponse,
  UpdateProfileRequest,
  UpdateProfileResponse,
  UserProfileResponse
} from '../models/profile.model';

@Injectable({
  providedIn: 'root'
})
export class ProfileApiService {
  private apiUrl = `${environment.apiUrl}/user`;
  private readonly http = inject(HttpClient);

  getProfile(): Observable<UserProfileResponse> {
    return this.http.get<UserProfileResponse>(`${this.apiUrl}/profile`);
  }

  updateProfile(request: UpdateProfileRequest): Observable<UpdateProfileResponse> {
    return this.http.put<UpdateProfileResponse>(`${this.apiUrl}/profile`, request);
  }

  changeEmail(request: ChangeEmailRequest): Observable<ChangeEmailResponse> {
    return this.http.post<ChangeEmailResponse>(`${this.apiUrl}/change-email`, request);
  }

  confirmNewEmail(request: ConfirmEmailChangeRequest): Observable<ConfirmEmailChangeResponse> {
    return this.http.post<ConfirmEmailChangeResponse>(`${this.apiUrl}/confirm-email-change`, request);
  }

  updatePicture(file: File): Observable<UpdateProfilePictureResponse> {
    const formData = new FormData();
    formData.append('file', file);

    return this.http.post<UpdateProfilePictureResponse>(
      `${this.apiUrl}/profile/picture`,
      formData
    );
  }

  deletePicture(): Observable<DeleteProfilePictureResponse> {
    return this.http.delete<DeleteProfilePictureResponse>(`${this.apiUrl}/profile/picture`);
  }

  changePassword(request: ChangePasswordRequest): Observable<ChangePasswordResponse> {
    return this.http.post<ChangePasswordResponse>(`${this.apiUrl}/change-password`, request);
  }

  completeProfile(request: CompleteProfileRequest): Observable<CompleteProfileResponse> {
    return this.http.post<CompleteProfileResponse>(`${this.apiUrl}/complete-profile`, request);
  }
}
