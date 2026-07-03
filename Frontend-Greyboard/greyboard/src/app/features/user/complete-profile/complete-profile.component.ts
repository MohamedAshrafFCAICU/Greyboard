import { Component, inject, OnInit, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, Validators, AbstractControl, ValidationErrors } from '@angular/forms';
import { Router } from '@angular/router';
import { ProfileService } from '../services/profile.service';
import { AuthService } from '../../../core/auth/auth.service';

function passwordsMatch(control: AbstractControl) {
  const p = control.get('password')?.value;
  const c = control.get('confirmPassword')?.value;
  return p === c ? null : { mismatch: true };
}

function dateOfBirthValidator(control: AbstractControl): ValidationErrors | null {
  const value = control.value;
  if (!value) return { required: true };
  
  const selectedDate = new Date(value);
  const today = new Date();
  const minDate = new Date();
  minDate.setFullYear(today.getFullYear() - 120);
  const maxDate = new Date();
  maxDate.setFullYear(today.getFullYear() - 13);
  
  if (isNaN(selectedDate.getTime())) {
    return { invalidDate: true };
  }
  
  if (selectedDate > today) {
    return { futureDate: true };
  }
  
  if (selectedDate < minDate) {
    return { tooOld: true };
  }
  
  if (selectedDate > maxDate) {
    return { tooYoung: true };
  }
  
  return null;
}

@Component({
  selector: 'app-complete-profile',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './complete-profile.component.html',
  styleUrl: './complete-profile.component.css',
})
export class CompleteProfileComponent implements OnInit {
  private readonly profileService = inject(ProfileService);
  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);
  private readonly cdr = inject(ChangeDetectorRef);

  isLoading = false;
  errorMessage = '';
  fieldErrors: { field: string; message: string }[] = [];
  showPassword = false;
  showConfirm = false;

  form = this.fb.group({
    username:        ['', [Validators.required, Validators.minLength(3), Validators.maxLength(30), Validators.pattern(/^[a-zA-Z0-9_]+$/)]],
    password:        ['', [Validators.required, Validators.minLength(8), Validators.pattern(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&#])[A-Za-z\d@$!%*?&#]{8,}$/)]],
    confirmPassword: ['', Validators.required],
    dateOfBirth:     ['', [Validators.required, dateOfBirthValidator]],
    country:         ['', [Validators.required, Validators.pattern(/^[a-zA-Z\s]+$/)]],
  }, { validators: passwordsMatch });

  ngOnInit(): void {
    // If profile already complete (dateOfBirth set), skip this page
    this.profileService.getProfile().subscribe({
      next: (res) => {
        if (res.success && res.data.dateOfBirth) {
          this.router.navigate(['/courses']);
        }
        this.cdr.markForCheck();
      }
    });
  }

  get f() { return this.form.controls; }

  onSubmit(): void {
    if (this.form.invalid) { this.form.markAllAsTouched(); return; }
    this.isLoading = true;
    this.errorMessage = '';
    this.fieldErrors = [];

    const val = this.form.value;
    this.profileService.completeProfile({
      username:        val.username!,
      password:        val.password!,
      confirmPassword: val.confirmPassword!,
      dateOfBirth:     val.dateOfBirth!,
      country:         val.country!,
    }).subscribe({
      next: (res) => {
        this.isLoading = false;
        if (res.success) {
          // Update stored session with new tokens
          const rememberMe = !!localStorage.getItem('accessToken');
          const keys = ['accessToken', 'refreshToken', 'expiresAt', 'userFullName', 'email', 'role'] as const;
          const storage = rememberMe ? localStorage : sessionStorage;
          keys.forEach(k => { localStorage.removeItem(k); sessionStorage.removeItem(k); });
          storage.setItem('accessToken',  res.data.accessToken);
          storage.setItem('refreshToken', res.data.refreshToken);
          storage.setItem('expiresAt',    res.data.expiresAt);
          storage.setItem('userFullName', res.data.userFullName);
          storage.setItem('email',        res.data.email);
          storage.setItem('role',         res.data.role);
          this.router.navigate(['/courses']);
        }
        this.cdr.markForCheck();
      },
      error: (err) => {
        this.isLoading = false;
        const body = err?.error;
        if (body?.errors) {
          // Handle both array and object error formats
          if (Array.isArray(body.errors)) {
            this.fieldErrors = body.errors;
          } else {
            this.fieldErrors = Object.entries(body.errors).map(([field, msgs]) => ({
              field,
              message: Array.isArray(msgs) ? (msgs as string[])[0] : String(msgs)
            }));
          }
          
          // Mark fields with backend errors as touched and set custom errors
          this.fieldErrors.forEach(err => {
            const control = this.form.get(err.field);
            if (control) {
              control.markAsTouched();
              control.setErrors({ backend: err.message });
            }
          });
        } else {
          this.errorMessage = body?.message || 'Failed to complete profile.';
        }
        this.cdr.markForCheck();
      }
    });
  }
}
