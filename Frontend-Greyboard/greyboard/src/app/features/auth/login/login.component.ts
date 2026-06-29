import { Component, inject, OnInit } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../../core/auth/auth-service';
import { SsoService } from '../../../core/auth/sso.service';
import { loginRequest, ExternalProvider } from '../../../core/auth/auth.model';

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
  isSsoLoading: 'google' | 'microsoft' | null = null;
  errorMessage = '';
  showPassword = false;
  successMessage = '';

  private readonly authService = inject(AuthService);
  private readonly ssoService = inject(SsoService);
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

  private returnUrl = '/profile';

  ngOnInit(): void {
    this.returnUrl = this.route.snapshot.queryParamMap.get('returnUrl') ?? '/profile';

    const emailConfirmed = this.route.snapshot.queryParamMap.get('emailConfirmed');
    const registered = this.route.snapshot.queryParamMap.get('registered');
    const info = this.route.snapshot.queryParamMap.get('info');

    if (emailConfirmed === 'true') {
      this.successMessage = 'Email confirmed successfully. You can now log in.';
    } else if (registered === 'true') {
      this.successMessage = 'Registration successful. Please check your email to confirm your account.';
    } else if (info) {
      this.successMessage = info;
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

    const rememberMe: boolean = this.loginForm.get('rememberMe')?.value === true;

    this.authService.login(payload, rememberMe).subscribe({
      next: (res) => {
        this.isLoading = false;
        if (res.success) {
          this.navigateByRole(res.data.role);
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

  async loginWithGoogle(): Promise<void> {
    this.errorMessage = '';
    this.isSsoLoading = 'google';
    const rememberMe: boolean = this.loginForm.get('rememberMe')?.value === true;
    try {
      const token = await this.ssoService.getGoogleToken();
      this.authService.externalLogin(ExternalProvider.Google, token, rememberMe).subscribe({
        next: (res) => {
          this.isSsoLoading = null;
          if (res.statusCode === 200) {
            if (res.data.isNewUser) {
              this.router.navigate(['/complete-profile']);
            } else {
              this.navigateByRole(res.data.role);
            }
          } else {
            this.errorMessage = res.message || 'Google sign-in failed.';
          }
        },
        error: (err: { error?: { message?: string } }) => {
          this.errorMessage = err?.error?.message || 'Google sign-in failed.';
          this.isSsoLoading = null;
        }
      });
    } catch (err: any) {
      // Don't show error if user simply cancelled
      const msg: string = err?.message ?? '';
      if (!msg.toLowerCase().includes('cancel') && !msg.toLowerCase().includes('dismiss') && !msg.toLowerCase().includes('closed')) {
        this.errorMessage = msg || 'Google sign-in failed.';
      }
      this.isSsoLoading = null;
    }
  }

  async loginWithMicrosoft(): Promise<void> {
    this.errorMessage = '';
    this.isSsoLoading = 'microsoft';
    const rememberMe: boolean = this.loginForm.get('rememberMe')?.value === true;
    try {
      const token = await this.ssoService.getMicrosoftToken();
      this.authService.externalLogin(ExternalProvider.Microsoft, token, rememberMe).subscribe({
        next: (res) => {
          this.isSsoLoading = null;
          if (res.statusCode === 200) {
            if (res.data.isNewUser) {
              this.router.navigate(['/complete-profile']);
            } else {
              this.navigateByRole(res.data.role);
            }
          } else {
            this.errorMessage = res.message || 'Microsoft sign-in failed.';
          }
        },
        error: (err: { error?: { message?: string } }) => {
          this.errorMessage = err?.error?.message || 'Microsoft sign-in failed.';
          this.isSsoLoading = null;
        }
      });
    } catch (err: any) {
      const msg: string = err?.message ?? '';
      if (!msg.toLowerCase().includes('cancel') && !msg.toLowerCase().includes('dismiss') && !msg.toLowerCase().includes('closed') && !msg.toLowerCase().includes('user_cancelled')) {
        this.errorMessage = msg || 'Microsoft sign-in failed.';
      }
      this.isSsoLoading = null;
    }
  }

  private navigateByRole(role: string): void {
    // If there's a returnUrl (e.g. from confirm-email-change), use it — but not if it would
    // land an admin on the user layout or a non-admin on the admin area.
    const hasReturnUrl = this.returnUrl && this.returnUrl !== '/profile';
    if (role === 'Admin') {
      this.router.navigate(hasReturnUrl && this.returnUrl.startsWith('/admin') ? [this.returnUrl] : ['/admin']);
    } else {
      this.router.navigate(hasReturnUrl && !this.returnUrl.startsWith('/admin') ? [this.returnUrl] : ['/profile']);
    }
  }
}
