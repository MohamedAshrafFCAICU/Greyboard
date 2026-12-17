import { Component, inject, OnInit, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../../core/auth/auth.service';
import { SsoService } from '../../../core/auth/sso.service';
import { LoginRequest, ExternalProvider } from '../../../core/auth/auth.model';

@Component({
  standalone: true,
  selector: 'app-login',
  imports: [ReactiveFormsModule, CommonModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './login.component.html',
  styleUrl: './login.component.css',
})
export class LoginComponent implements OnInit {
  loginForm: FormGroup;
  isLoading = false;
  isSsoLoading: 'google' | null = null;
  errorMessage = '';
  showPassword = false;
  successMessage = '';

  private readonly authService = inject(AuthService);
  private readonly ssoService = inject(SsoService);
  private readonly fb = inject(FormBuilder);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly cdr = inject(ChangeDetectorRef);

  constructor() {
    this.loginForm = this.fb.group({
      username: ['', [Validators.required]],
      password: ['', [Validators.required]],
      rememberMe: [false],
    });
  }

  private returnUrl = '/courses';

  ngOnInit(): void {
    this.returnUrl = this.route.snapshot.queryParamMap.get('returnUrl') ?? '/courses';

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

  togglePassword() { this.showPassword = !this.showPassword; this.cdr.markForCheck(); }

  onSubmit(): void {
    this.errorMessage = '';
    if (this.loginForm.invalid) {
      this.loginForm.markAllAsTouched();
      return;
    }

    this.isLoading = true;

    const payload: LoginRequest = {
      username: this.f['username'].value.trim(),
      password: this.f['password'].value,
    };

    const rememberMe: boolean = this.loginForm.get('rememberMe')?.value === true;

    this.authService.login(payload, rememberMe).subscribe({
      next: (res) => {
        this.isLoading = false;
        this.cdr.markForCheck();
        if (res.success) {
          this.navigateByRole(res.data.role);
        } else {
          this.errorMessage = res.message || 'Login failed. Please try again.';
        }
      },
      error: (err: { error?: { message?: string } }) => {
        this.errorMessage = err?.error?.message || 'Invalid username or password.';
        this.isLoading = false;
        this.cdr.markForCheck();
      }
    });
  }

  async loginWithGoogle(): Promise<void> {
    this.errorMessage = '';

    // Inside Greyboard Desktop App: open the system browser for instant Google SSO, then deep-link back
    if (window.greyboardDesktop?.isProtectedDesktop && window.greyboardDesktop.openExternalUrl) {
      const ssoUrl = `${window.location.origin}/desktop-sso?returnUrl=${encodeURIComponent(this.returnUrl || '/courses')}`;
      this.successMessage = 'Opening your web browser for fast Google sign-in. Complete sign-in there and you will return here automatically.';
      this.cdr.markForCheck();
      try {
        await window.greyboardDesktop.openExternalUrl(ssoUrl);
      } catch {
        this.errorMessage = 'Could not open external browser. Please sign in with email and password.';
        this.successMessage = '';
        this.cdr.markForCheck();
      }
      return;
    }

    this.isSsoLoading = 'google';
    const rememberMe: boolean = this.loginForm.get('rememberMe')?.value === true;
    try {
      const token = await this.ssoService.getGoogleToken();
      this.authService.externalLogin(ExternalProvider.Google, token, rememberMe).subscribe({
        next: (res) => {
          this.isSsoLoading = null;
          this.cdr.markForCheck();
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
          this.cdr.markForCheck();
        }
      });
    } catch (err: any) {
      const msg: string = err?.message ?? '';
      if (!msg.toLowerCase().includes('cancel') && !msg.toLowerCase().includes('dismiss') && !msg.toLowerCase().includes('closed')) {
        this.errorMessage = msg || 'Google sign-in failed.';
      }
      this.isSsoLoading = null;
      this.cdr.markForCheck();
    }
  }


  private navigateByRole(role: string): void {
    const hasReturnUrl = this.returnUrl && this.returnUrl !== '/profile' && this.returnUrl !== '/courses';
    if (role === 'Admin') {
      this.router.navigate(hasReturnUrl && this.returnUrl.startsWith('/admin') ? [this.returnUrl] : ['/admin']);
    } else {
      this.router.navigate(hasReturnUrl && !this.returnUrl.startsWith('/admin') ? [this.returnUrl] : ['/courses']);
    }
  }
}
