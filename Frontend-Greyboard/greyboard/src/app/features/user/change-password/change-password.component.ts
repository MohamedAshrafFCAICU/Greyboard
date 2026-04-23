import { Component, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators, AbstractControl } from '@angular/forms';
import { Router, RouterModule } from '@angular/router';
import { ProfileService } from '../services/profile-service.service';

function passwordsMatch(control: AbstractControl) {
  const np = control.get('newPassword')?.value;
  const cp = control.get('confirmNewPassword')?.value;
  return np === cp ? null : { mismatch: true };
}

@Component({
  selector: 'app-change-password',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, RouterModule],
  templateUrl: './change-password.component.html',
})
export class ChangePasswordComponent {
  private readonly profileService = inject(ProfileService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);

  form = this.fb.group({
    currentPassword:    ['', Validators.required],
    newPassword:        ['', [Validators.required, Validators.minLength(8)]],
    confirmNewPassword: ['', Validators.required],
  }, { validators: passwordsMatch });

  isLoading = false;
  successMessage = '';
  errorMessage = '';
  fieldErrors: { field: string; message: string }[] = [];
  showCurrent = false;
  showNew = false;
  showConfirm = false;

  get f() { return this.form.controls; }

  onSubmit(): void {
    if (this.form.invalid) { this.form.markAllAsTouched(); return; }
    this.isLoading = true;
    this.errorMessage = '';
    this.fieldErrors = [];

    this.profileService.changePassword({
      currentPassword:    this.f['currentPassword'].value!,
      newPassword:        this.f['newPassword'].value!,
      confirmNewPassword: this.f['confirmNewPassword'].value!,
    }).subscribe({
      next: (res) => {
        this.isLoading = false;
        if (res.success) {
          this.successMessage = res.data.message;
        }
      },
      error: (err) => {
        this.isLoading = false;
        const body = err?.error;
        if (body?.errors?.length) {
          this.fieldErrors = body.errors;
        } else {
          this.errorMessage = body?.message || 'Failed to change password.';
        }
      }
    });
  }

  goBack(): void { this.router.navigate(['/profile']); }
}
