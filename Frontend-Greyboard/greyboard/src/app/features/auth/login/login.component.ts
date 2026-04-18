import { Component, inject, OnInit } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../../core/auth/auth-service';
import { loginRequest } from '../../../core/auth/auth.model';

@Component({
  standalone: true,
  selector: 'app-login',
  imports: [ReactiveFormsModule, CommonModule, RouterModule],
  templateUrl: './login.component.html',
  styleUrl: './login.component.css',
})
export class LoginComponent implements OnInit {
  loginForm: FormGroup;
  isLoading = false;
  errorMessage = '';
  showPassword = false;
  successMessage = '';

  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);

  constructor() {
    this.loginForm = this.fb.group({
      username: ['', [Validators.required]],
      password: ['', [Validators.required]],
      rememberMe: [false],
    });
  }

  ngOnInit(): void {
    const emailConfirmed = this.route.snapshot.queryParamMap.get('emailConfirmed');
    const registered = this.route.snapshot.queryParamMap.get('registered');
    if (emailConfirmed === 'true') {
      this.successMessage = 'Email confirmed successfully. You can now log in.';
    } else if (registered === 'true') {
      this.successMessage = 'Registration successful. Please check your email to confirm your account.';
    }
  }

  get f() { return this.loginForm.controls; }

  togglePassword() { this.showPassword = !this.showPassword; }

  onSubmit(): void {
    this.errorMessage = '';
    if (this.loginForm.invalid) {
      this.loginForm.markAllAsTouched();
      return;
    }

    this.isLoading = true;

    const payload: loginRequest = {
      username: this.f['username'].value.trim(),
      password: this.f['password'].value,
    };

    const rememberMe = !!this.f['rememberMe'].value;

    this.authService.login(payload, rememberMe).subscribe({
      next: (res) => {
        this.isLoading = false;
        if (res.success) {
          const role = res.data.role;
          if (role === 'Admin') {
            this.router.navigate(['/adminDashboard']);
          } else {
            this.router.navigate(['/dashboard']);
          }
        } else {
          this.errorMessage = res.message || 'Login failed. Please try again.';
        }
      },
      error: (err: { error?: { message?: string } }) => {
        this.errorMessage = err?.error?.message || 'Invalid username or password.';
        this.isLoading = false;
      }
    });
  }
}
