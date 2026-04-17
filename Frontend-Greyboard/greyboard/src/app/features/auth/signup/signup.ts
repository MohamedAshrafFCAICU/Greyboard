import { Component } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule, AbstractControl, ValidationErrors } from '@angular/forms';
import { CommonModule } from '@angular/common';
import { Router, RouterModule } from '@angular/router';
import { AuthService } from '../../../core/auth/auth-service';
import { registerRequest, registerResponse } from '../../../core/auth/auth.model';
import { inject } from '@angular/core';

function passwordMatchValidator(control: AbstractControl): ValidationErrors | null {
  const password = control.get('password')?.value;
  const confirm = control.get('confirmPassword')?.value;
  return password && confirm && password !== confirm ? { passwordMismatch: true } : null;
}

@Component({
  standalone: true,
  selector: 'app-signup',
  imports: [ReactiveFormsModule, CommonModule, RouterModule],
  templateUrl: './signup.html',
  styleUrl: './signup.css',
})
export class Signup {
  
  signupForm: FormGroup;
  isLoading = false;
  errorMessage = '';
  registrationEmail = '';
  registrationSuccess = false;
  showPassword = false;
  showConfirmPassword = false;

  readonly PASSWORD_REGEX = /^(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]).{8,}$/;

  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);

  constructor() {
    this.signupForm = this.fb.group({
      firstName:       ['', [Validators.required, Validators.pattern(/^[A-Za-z\s'-]{2,50}$/)]],
      lastName:        ['', [Validators.required, Validators.pattern(/^[A-Za-z\s'-]{2,50}$/)]],
      username:        ['', [Validators.required, Validators.minLength(3), Validators.pattern(/^[A-Za-z0-9_]{3,30}$/)]],
      email:           ['', [Validators.required, Validators.email]],
      password:        ['', [Validators.required, Validators.pattern(this.PASSWORD_REGEX)]],
      confirmPassword: ['', Validators.required],
      title:           [''],
      phoneCode:       ['+1'],
      phone:           ['', [Validators.pattern(/^\d{6,14}$/)]],
      dateOfBirth:     ['', Validators.required],
      country:         ['', Validators.required],
    }, { validators: passwordMatchValidator });
  }

  get f() { return this.signupForm.controls; }

  get hasUppercase(): boolean  { return /[A-Z]/.test(this.f['password'].value ?? ''); }
  get hasNumber(): boolean     { return /[0-9]/.test(this.f['password'].value ?? ''); }
  get hasSpecial(): boolean    { return /[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]/.test(this.f['password'].value ?? ''); }

  togglePassword()        { this.showPassword = !this.showPassword; }
  toggleConfirmPassword() { this.showConfirmPassword = !this.showConfirmPassword; }

  private formatDate(value: string): string {
    if (!value) return '';
    const d = new Date(value);
    const yyyy = d.getFullYear();
    const mm = String(d.getMonth() + 1).padStart(2, '0');
    const dd = String(d.getDate()).padStart(2, '0');
    return `${yyyy}-${mm}-${dd}`;
  }

  onSubmit(): void {
    this.errorMessage = '';
    if (this.signupForm.invalid) {
      this.signupForm.markAllAsTouched();
      return;
    }

    this.isLoading = true;

    const payload: registerRequest = {
      firstName:       this.f['firstName'].value,
      lastName:        this.f['lastName'].value,
      username:        this.f['username'].value,
      email:           this.f['email'].value,
      password:        this.f['password'].value,
      confirmPassword: this.f['confirmPassword'].value,
      title:           this.f['title'].value || undefined,
      phoneNumber:     this.f['phone'].value ? `${this.f['phoneCode'].value}${this.f['phone'].value}` : undefined,
      dateOfBirth:     this.formatDate(this.f['dateOfBirth'].value),
      country:         this.f['country'].value,
    };

    this.authService.register(payload).subscribe({
      next: (res: registerResponse) => {
        this.isLoading = false;
        this.registrationEmail = res.data.email;
        this.registrationSuccess = true;
        this.signupForm.reset({ phoneCode: '+1' });
      },
      error: (err: { error?: { message?: string } }) => {
        this.errorMessage = err?.error?.message || 'Registration failed. Please try again later.';
        this.isLoading = false;
      }
    });
  }
}
