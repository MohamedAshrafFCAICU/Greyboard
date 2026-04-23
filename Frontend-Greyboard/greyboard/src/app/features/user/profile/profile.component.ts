import { Component, inject, OnInit, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, AbstractControl } from '@angular/forms';
import { RouterModule } from '@angular/router';
import { ProfileService } from '../services/profile-service.service';
import { UserProfile, UpdateProfileRequest } from '../models/profile.model';
import { environment } from '../../../../environments/environment';

function passwordsMatch(control: AbstractControl) {
  const np = control.get('newPassword')?.value;
  const cp = control.get('confirmNewPassword')?.value;
  return np === cp ? null : { mismatch: true };
}

@Component({
  selector: 'app-profile',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, RouterModule],
  templateUrl: './profile.component.html',
  styleUrl: './profile.component.css',
})
export class ProfileComponent implements OnInit {
  private readonly profileService = inject(ProfileService);
  private readonly fb = inject(FormBuilder);

  profile = signal<UserProfile | null>(null);
  activeTab: 'personal' | 'security' = 'personal';
  isEditing = false;
  isSaving = false;
  isUploadingPicture = false;
  successMessage = '';
  errorMessage = '';

  // Security panel state
  activeSecurityPanel: 'email' | 'password' | null = null;
  isEmailSubmitting = false;
  emailSuccess = '';
  emailError = '';
  isPasswordSubmitting = false;
  passwordSuccess = '';
  passwordError = '';
  passwordFieldErrors: { field: string; message: string }[] = [];
  showCurrentPw = false;
  showNewPw = false;
  showConfirmPw = false;

  profileForm!: FormGroup;
  emailForm!: FormGroup;
  passwordForm!: FormGroup;

  ngOnInit(): void {
    this.profileForm = this.fb.group({
      firstName:   ['', [Validators.required, Validators.maxLength(100), Validators.pattern(/^[a-zA-Z\s'-]+$/)]],
      lastName:    ['', [Validators.required, Validators.maxLength(100), Validators.pattern(/^[a-zA-Z\s'-]+$/)]],
      phoneNumber: ['', [Validators.pattern(/^\+?[1-9]\d{1,14}$/)]],
      country:     ['', [Validators.required, Validators.pattern(/^[a-zA-Z\s]+$/)]],
      dateOfBirth: ['', Validators.required],
      title:       ['', [Validators.maxLength(50), Validators.pattern(/^[a-zA-Z.\s]*$/)]],
    });

    this.emailForm = this.fb.group({
      newEmail: ['', [Validators.required, Validators.email]],
    });

    this.passwordForm = this.fb.group({
      currentPassword:    ['', Validators.required],
      newPassword:        ['', [Validators.required, Validators.minLength(8)]],
      confirmNewPassword: ['', Validators.required],
    }, { validators: passwordsMatch });

    this.loadProfile();
  }

  loadProfile(): void {
    this.profileService.getProfile().subscribe({
      next: (res) => {
        if (res.success) {
          this.profile.set(res.data);
          this.patchForm(res.data);
        }
      },
      error: () => { this.errorMessage = 'Failed to load profile.'; }
    });
  }

  private patchForm(p: UserProfile): void {
    this.profileForm.patchValue({
      firstName:   p.firstName,
      lastName:    p.lastName,
      phoneNumber: p.phoneNumber ?? '',
      country:     p.country ?? '',
      dateOfBirth: p.dateOfBirth ?? '',
      title:       p.title ?? '',
    });
  }

  get initials(): string {
    const p = this.profile();
    if (!p) return '';
    return `${p.firstName[0] ?? ''}${p.lastName[0] ?? ''}`.toUpperCase();
  }

  get pictureUrl(): string | null {
    const url = this.profile()?.pictureUrl;
    if (!url) return null;
    return url.startsWith('http') ? url : `${environment.apiUrl.replace('/api', '')}/${url}`;
  }

  startEdit(): void {
    this.isEditing = true;
    this.successMessage = '';
    this.errorMessage = '';
    if (this.profile()) this.patchForm(this.profile()!);
  }

  cancelEdit(): void {
    this.isEditing = false;
    if (this.profile()) this.patchForm(this.profile()!);
  }

  saveProfile(): void {
    if (this.profileForm.invalid) { this.profileForm.markAllAsTouched(); return; }
    this.isSaving = true;
    this.errorMessage = '';

    const req: UpdateProfileRequest = {
      firstName:   this.profileForm.value.firstName.trim(),
      lastName:    this.profileForm.value.lastName.trim(),
      phoneNumber: this.profileForm.value.phoneNumber || null,
      country:     this.profileForm.value.country.trim(),
      dateOfBirth: this.profileForm.value.dateOfBirth,
      title:       this.profileForm.value.title || null,
    };

    this.profileService.updateProfile(req).subscribe({
      next: (res) => {
        this.isSaving = false;
        if (res.success) {
          this.profile.set(res.data);
          this.isEditing = false;
          this.successMessage = 'Profile updated successfully.';
        }
      },
      error: (err) => {
        this.isSaving = false;
        this.errorMessage = err?.error?.message || 'Failed to update profile.';
      }
    });
  }

  onPictureSelected(event: Event): void {
    const file = (event.target as HTMLInputElement).files?.[0];
    if (!file) return;
    this.isUploadingPicture = true;
    this.errorMessage = '';

    this.profileService.updatePicture(file).subscribe({
      next: (res) => {
        this.isUploadingPicture = false;
        if (res.success) this.profile.set(res.data);
      },
      error: (err) => {
        this.isUploadingPicture = false;
        this.errorMessage = err?.error?.message || 'Failed to upload picture.';
      }
    });
  }

  deletePicture(): void {
    this.profileService.deletePicture().subscribe({
      next: (res) => { if (res.success) this.profile.set(res.data); },
      error: (err) => { this.errorMessage = err?.error?.message || 'Failed to delete picture.'; }
    });
  }

  toggleSecurityPanel(panel: 'email' | 'password'): void {
    if (this.activeSecurityPanel === panel) {
      this.activeSecurityPanel = null;
    } else {
      this.activeSecurityPanel = panel;
      this.emailSuccess = '';
      this.emailError = '';
      this.passwordSuccess = '';
      this.passwordError = '';
      this.passwordFieldErrors = [];
      this.emailForm.reset();
      this.passwordForm.reset();
    }
  }

  submitEmailChange(): void {
    if (this.emailForm.invalid) { this.emailForm.markAllAsTouched(); return; }
    this.isEmailSubmitting = true;
    this.emailError = '';

    this.profileService.changeEmail({ newEmail: this.emailForm.value.newEmail }).subscribe({
      next: (res) => {
        this.isEmailSubmitting = false;
        if (res.success) {
          this.emailSuccess = res.data.message;
        }
      },
      error: (err) => {
        this.isEmailSubmitting = false;
        this.emailError = err?.error?.message || 'Failed to send verification email.';
      }
    });
  }

  submitPasswordChange(): void {
    if (this.passwordForm.invalid) { this.passwordForm.markAllAsTouched(); return; }
    this.isPasswordSubmitting = true;
    this.passwordError = '';
    this.passwordFieldErrors = [];

    this.profileService.changePassword({
      currentPassword:    this.passwordForm.value.currentPassword,
      newPassword:        this.passwordForm.value.newPassword,
      confirmNewPassword: this.passwordForm.value.confirmNewPassword,
    }).subscribe({
      next: (res) => {
        this.isPasswordSubmitting = false;
        if (res.success) {
          this.passwordSuccess = res.data.message;
          this.passwordForm.reset();
        }
      },
      error: (err) => {
        this.isPasswordSubmitting = false;
        const body = err?.error;
        if (body?.errors?.length) {
          this.passwordFieldErrors = body.errors;
        } else {
          this.passwordError = body?.message || 'Failed to change password.';
        }
      }
    });
  }

  get f() { return this.profileForm.controls; }
  get ef() { return this.emailForm.controls; }
  get pf() { return this.passwordForm.controls; }
}
