import { Component, inject, OnInit, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule, AbstractControl, ValidationErrors } from '@angular/forms';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../../core/auth/auth.service';

function passwordMatchValidator(control: AbstractControl): ValidationErrors | null {
  const pw = control.get('newPassword')?.value;
  const confirm = control.get('confirmNewPassword')?.value;
  return pw && confirm && pw !== confirm ? { passwordMismatch: true } : null;
}

@Component({
  selector: 'app-reset-password',
  standalone: true,
  imports: [ReactiveFormsModule, CommonModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './reset-password.component.html',
  styleUrl: './reset-password.component.css',
})
export class ResetPasswordComponent implements OnInit {
  form: FormGroup;
  isLoading = false;
  errorMessage = '';
  showPassword = false;
  showConfirm = false;
  isSuccess = false;
  countdown = 5;
  private code = '';

  readonly PASSWORD_REGEX = /^(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]).{8,}$/;

  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly cdr = inject(ChangeDetectorRef);

  constructor() {
    this.form = this.fb.group({
      newPassword:        ['', [Validators.required, Validators.pattern(this.PASSWORD_REGEX)]],
      confirmNewPassword: ['', Validators.required],
    }, { validators: passwordMatchValidator });
  }

  ngOnInit(): void {
    this.code = this.route.snapshot.queryParamMap.get('code') ?? '';
  }

  get f() { return this.form.controls; }
  get hasUppercase(): boolean { return /[A-Z]/.test(this.f['newPassword'].value ?? ''); }
  get hasNumber(): boolean    { return /[0-9]/.test(this.f['newPassword'].value ?? ''); }
  get hasSpecial(): boolean   { return /[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]/.test(this.f['newPassword'].value ?? ''); }

  togglePassword() { this.showPassword = !this.showPassword; this.cdr.markForCheck(); }
  toggleConfirm()  { this.showConfirm  = !this.showConfirm; this.cdr.markForCheck(); }

  onSubmit(): void {
    this.errorMessage = '';
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    this.isLoading = true;
    this.authService.resetPassword({
      code:               this.code,
      newPassword:        this.f['newPassword'].value,
      confirmNewPassword: this.f['confirmNewPassword'].value,
    }).subscribe({
      next: () => {
        this.isLoading = false;
        this.isSuccess = true;
        this.cdr.markForCheck();
        this.startCountdown();
      },
      error: (err: { error?: { message?: string } }) => {
        this.errorMessage = err?.error?.message || 'Reset failed. The link may have expired.';
        this.isLoading = false;
        this.cdr.markForCheck();
      }
    });
  }

  private startCountdown(): void {
    const interval = setInterval(() => {
      this.countdown--;
      this.cdr.markForCheck();
      if (this.countdown <= 0) {
        clearInterval(interval);
        this.router.navigate(['/login']);
      }
    }, 1000);
  }
}
