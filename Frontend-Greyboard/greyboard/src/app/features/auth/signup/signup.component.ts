import { Component, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule, AbstractControl, ValidationErrors } from '@angular/forms';
import { CommonModule } from '@angular/common';
import { Router, RouterModule } from '@angular/router';
import { AuthService } from '../../../core/auth/auth.service';
import { RegisterRequest, RegisterResponse } from '../../../core/auth/auth.model';
import { inject } from '@angular/core';

function passwordMatchValidator(control: AbstractControl): ValidationErrors | null {
  const password = control.get('password')?.value;
  const confirm = control.get('confirmPassword')?.value;
  return password && confirm && password !== confirm ? { passwordMismatch: true } : null;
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
  standalone: true,
  selector: 'app-signup',
  imports: [ReactiveFormsModule, CommonModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './signup.component.html',
  styleUrl: './signup.component.css',
})
export class SignupComponent {
  
  signupForm: FormGroup;
  isLoading = false;
  errorMessage = '';
  fieldErrors: { field: string; message: string }[] = [];
  registrationEmail = '';
  registrationSuccess = false;
  showPassword = false;
  showConfirmPassword = false;

  readonly PASSWORD_REGEX = /^(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]).{8,}$/;

  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);
  private readonly cdr = inject(ChangeDetectorRef);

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
      dateOfBirth:     ['', [Validators.required, dateOfBirthValidator]],
      country:         ['', Validators.required],
    }, { validators: passwordMatchValidator });
  }

  get f() { return this.signupForm.controls; }

  get hasUppercase(): boolean  { return /[A-Z]/.test(this.f['password'].value ?? ''); }
  get hasNumber(): boolean     { return /[0-9]/.test(this.f['password'].value ?? ''); }
  get hasSpecial(): boolean    { return /[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>\/?]/.test(this.f['password'].value ?? ''); }

  togglePassword()        { this.showPassword = !this.showPassword; this.cdr.markForCheck(); }
  toggleConfirmPassword() { this.showConfirmPassword = !this.showConfirmPassword; this.cdr.markForCheck(); }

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
    this.fieldErrors = [];
    if (this.signupForm.invalid) {
      this.signupForm.markAllAsTouched();
      return;
    }

    this.isLoading = true;

    const payload: RegisterRequest = {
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
      next: (res: RegisterResponse) => {
        this.isLoading = false;
        this.registrationEmail = res.data.email;
        this.registrationSuccess = true;
        this.signupForm.reset({ phoneCode: '+1' });
        this.cdr.markForCheck();
      },
      error: (err: any) => {
        this.isLoading = false;
        const body = err?.error;
        
        // Handle field-specific errors from backend
        if (body?.errors) {
          if (Array.isArray(body.errors)) {
            this.fieldErrors = body.errors;
          } else {
            // Convert object format to array
            this.fieldErrors = Object.entries(body.errors).map(([field, msgs]) => ({
              field,
              message: Array.isArray(msgs) ? (msgs as string[])[0] : String(msgs)
            }));
          }
          
          // Mark fields with backend errors as touched and set custom errors
          this.fieldErrors.forEach(err => {
            const control = this.signupForm.get(err.field);
            if (control) {
              control.markAsTouched();
              control.setErrors({ backend: err.message });
            }
          });
        } else {
          this.errorMessage = body?.message || 'Registration failed. Please try again later.';
        }
        this.cdr.markForCheck();
      }
    });
  }
}
