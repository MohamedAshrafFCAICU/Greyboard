import { Injectable, inject, signal } from '@angular/core';
import { Observable, tap } from 'rxjs';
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
  UserProfile,
  UserProfileResponse
} from '../models/profile.model';
import { ProfileApiService } from '../api/profile-api.service';

@Injectable({
  providedIn: 'root'
})
export class ProfileService {
  private readonly profileApi = inject(ProfileApiService);

  // Shared profile state — consumed by layout topbar and profile page
  readonly currentProfile = signal<UserProfile | null>(null);

  getProfile(): Observable<UserProfileResponse> {
    return this.profileApi.getProfile().pipe(
      tap(res => { if (res.success) this.currentProfile.set(res.data); })
    );
  }

  updateProfile(request: UpdateProfileRequest): Observable<UpdateProfileResponse> {
    return this.profileApi.updateProfile(request).pipe(
      tap(res => { if (res.success) this.currentProfile.set(res.data); })
    );
  }

  changeEmail(request: ChangeEmailRequest): Observable<ChangeEmailResponse> {
    return this.profileApi.changeEmail(request);
  }

  confirmNewEmail(request: ConfirmEmailChangeRequest): Observable<ConfirmEmailChangeResponse> {
    return this.profileApi.confirmNewEmail(request);
  }

  updatePicture(file: File): Observable<UpdateProfilePictureResponse> {
    return this.profileApi.updatePicture(file).pipe(
      tap(res => { if (res.success) this.currentProfile.set(res.data); })
    );
  }

  deletePicture(): Observable<DeleteProfilePictureResponse> {
    return this.profileApi.deletePicture().pipe(
      tap(res => { if (res.success) this.currentProfile.set(res.data); })
    );
  }

  changePassword(request: ChangePasswordRequest): Observable<ChangePasswordResponse> {
    return this.profileApi.changePassword(request);
  }

  completeProfile(request: CompleteProfileRequest): Observable<CompleteProfileResponse> {
    return this.profileApi.completeProfile(request);
  }
}
