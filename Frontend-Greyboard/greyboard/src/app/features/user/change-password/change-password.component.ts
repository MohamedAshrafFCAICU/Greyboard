import { Component, inject, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators, AbstractControl, ValidationErrors, FormGroup } from '@angular/forms';
import { Router, RouterModule } from '@angular/router';
import { ProfileService } from '../services/profile.service';

@Component({
  selector: 'app-change-password',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './change-password.component.html',
  styleUrl: './change-password.component.css',
})
export class ChangePasswordComponent {
  private readonly profileService = inject(ProfileService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);
  private readonly cdr = inject(ChangeDetectorRef);

  form: FormGroup;
  isLoading = false;
  successMessage = '';
  errorMessage = '';
  showCurrent = false;
  showNew = false;
  showConfirm = false;

  constructor() {
    this.form = this.fb.group({
      currentPassword: ['', [Validators.required]],
      newPassword: ['', [
        Validators.required,
        Validators.minLength(8),
        Validators.pattern(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&#])[A-Za-z\d@$!%*?&#]{8,}$/)
      ]],
      confirmNewPassword: ['', [Validators.required]]
    });

    this.form.get('newPassword')?.addValidators(this.passwordsDifferent.bind(this));
    this.form.get('confirmNewPassword')?.addValidators(this.passwordsMatch.bind(this));

    this.form.get('currentPassword')?.valueChanges.subscribe(() => {
      const newPw = this.form.get('newPassword');
      newPw?.updateValueAndValidity({ emitEvent: false });
      if (newPw?.value) newPw.markAsTouched();
    });

    this.form.get('newPassword')?.valueChanges.subscribe(() => {
      const confirmPw = this.form.get('confirmNewPassword');
      confirmPw?.updateValueAndValidity({ emitEvent: false });
      if (confirmPw?.value) confirmPw.markAsTouched();
    });
  }

  passwordsDifferent(control: AbstractControl): ValidationErrors | null {
    if (!control.parent) return null;

    const current = control.parent.get('currentPassword')?.value;
    const newPass = control.value;

    if (!current || !newPass) return null;

    return current === newPass ? { samePassword: true } : null;
  }

  passwordsMatch(control: AbstractControl): ValidationErrors | null {
    if (!control.parent) return null;

    const newPass = control.parent.get('newPassword')?.value;
    const confirmPass = control.value;

    if (!newPass || !confirmPass) return null;

    return newPass === confirmPass ? null : { mismatch: true };
  }

  get f() { return this.form.controls; }

  get hasUppercase(): boolean { return /[A-Z]/.test(this.f['newPassword'].value ?? ''); }
  get hasLowercase(): boolean { return /[a-z]/.test(this.f['newPassword'].value ?? ''); }
  get hasNumber(): boolean { return /[0-9]/.test(this.f['newPassword'].value ?? ''); }
  get hasSpecial(): boolean { return /[@$!%*?&#]/.test(this.f['newPassword'].value ?? ''); }
  get hasMinLength(): boolean { return (this.f['newPassword'].value ?? '').length >= 8; }

  onSubmit(): void {
    this.form.markAllAsTouched();

    if (this.form.invalid) {
      return;
    }

    this.isLoading = true;
    this.errorMessage = '';
    this.successMessage = '';

    this.profileService.changePassword({
      currentPassword: this.f['currentPassword'].value!,
      newPassword: this.f['newPassword'].value!,
      confirmNewPassword: this.f['confirmNewPassword'].value!,
    }).subscribe({
      next: (res) => {
        this.isLoading = false;
        if (res.success) {
          this.successMessage = res.data.message;
          this.form.reset();
        }
        this.cdr.markForCheck();
      },
      error: (err) => {
        this.isLoading = false;
        const body = err?.error;

        if (body?.errors && typeof body.errors === 'object' && !Array.isArray(body.errors)) {
          Object.keys(body.errors).forEach((fieldName: string) => {
            const messages = body.errors[fieldName];
            if (Array.isArray(messages) && messages.length > 0) {
              const fieldMap: Record<string, string> = {
                'NewPassword': 'newPassword',
                'ConfirmNewPassword': 'confirmNewPassword',
                'CurrentPassword': 'currentPassword',
              };
              const controlName = fieldMap[fieldName] ?? fieldName.charAt(0).toLowerCase() + fieldName.slice(1);
              const control = this.form.get(controlName);
              if (control) {
                control.markAsTouched();
                control.setErrors({ backend: messages[0] });
              }
            }
          });
        } else if (body?.message) {
          this.errorMessage = body.message;
        } else {
          this.errorMessage = 'Failed to change password.';
        }
        this.cdr.markForCheck();
      }
    });
  }

  goBack(): void { this.router.navigate(['/profile']); }
}