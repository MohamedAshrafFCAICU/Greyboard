import { Component, OnInit, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { AuthService } from '../../../core/auth/auth.service';
import { SsoService } from '../../../core/auth/sso.service';
import { ExternalProvider } from '../../../core/auth/auth.model';

@Component({
  standalone: true,
  selector: 'app-desktop-sso',
  imports: [CommonModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    <div class="dsso-shell">
      <div class="dsso-card">
        <div class="dsso-logo">G</div>
        <h2 class="dsso-title">Greyboard Desktop Sign-In</h2>

        @if (status() === 'completing') {
          <p class="dsso-sub">
            <i class="fa-solid fa-spinner fa-spin me-2"></i>Finishing sign-in to Greyboard Desktop...
          </p>
        } @else if (status() === 'redirecting') {
          <p class="dsso-sub dsso-ok">
            <i class="fa-solid fa-circle-check me-2"></i>Signed in with Google! Returning to Greyboard Desktop App...
          </p>
          <p class="dsso-hint">
            If your browser prompts you, click <strong>Open Greyboard Desktop</strong>. You can close this browser tab once the app opens.
          </p>
          <a class="dsso-btn dsso-btn-primary" [href]="callbackDeepLink()">
            <i class="fa-solid fa-desktop me-2"></i>Open Greyboard Desktop App
          </a>
        } @else {
          <p class="dsso-sub">
            Sign in with your Google account in this browser and you will be redirected back to the Greyboard Desktop App automatically.
          </p>

          @if (errorMessage()) {
            <div class="dsso-error">{{ errorMessage() }}</div>
          }

          <button type="button" class="dsso-btn dsso-btn-google" (click)="startGoogleSignIn()" [disabled]="busy()">
            @if (busy()) {
              <i class="fa-solid fa-spinner fa-spin me-2"></i>Waiting for Google...
            } @else {
              <i class="fa-brands fa-google me-2"></i>Continue with Google
            }
          </button>

          <a class="dsso-back" routerLink="/login">Back to Web Login</a>
        }
      </div>
    </div>
  `,
  styles: [`
    .dsso-shell {
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      background: #f3f4f6;
      padding: 1.5rem;
    }
    .dsso-card {
      width: 100%;
      max-width: 430px;
      background: #ffffff;
      border-radius: 16px;
      padding: 2rem;
      box-shadow: 0 12px 32px rgba(15, 23, 42, 0.1);
      text-align: center;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 0.9rem;
    }
    .dsso-logo {
      width: 56px;
      height: 56px;
      border-radius: 14px;
      background: linear-gradient(135deg, #4B5563, #1F2937);
      color: #ffffff;
      font-size: 2rem;
      font-weight: 800;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .dsso-title {
      margin: 0;
      font-size: 1.3rem;
      font-weight: 700;
      color: #111827;
    }
    .dsso-sub {
      margin: 0;
      font-size: 0.92rem;
      color: #4b5563;
      line-height: 1.5;
    }
    .dsso-ok {
      color: #15803d;
      font-weight: 600;
    }
    .dsso-hint {
      margin: 0;
      font-size: 0.82rem;
      color: #6b7280;
    }
    .dsso-error {
      width: 100%;
      padding: 0.65rem 0.9rem;
      border-radius: 8px;
      background: #fef2f2;
      border: 1px solid #fecaca;
      color: #b91c1c;
      font-size: 0.85rem;
    }
    .dsso-btn {
      width: 100%;
      padding: 0.7rem 1rem;
      border-radius: 10px;
      font-weight: 600;
      font-size: 0.92rem;
      border: none;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      text-decoration: none;
    }
    .dsso-btn-google {
      background: #1f2937;
      color: #ffffff;
    }
    .dsso-btn-google:hover:not(:disabled) {
      background: #111827;
    }
    .dsso-btn-google:disabled {
      opacity: 0.65;
      cursor: not-allowed;
    }
    .dsso-btn-primary {
      background: #16a34a;
      color: #ffffff;
    }
    .dsso-btn-primary:hover {
      background: #15803d;
      color: #ffffff;
    }
    .dsso-back {
      font-size: 0.82rem;
      color: #6b7280;
      text-decoration: none;
      margin-top: 0.25rem;
    }
    .dsso-back:hover {
      text-decoration: underline;
    }
  `]
})
export class DesktopSsoComponent implements OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly authService = inject(AuthService);
  private readonly ssoService = inject(SsoService);
  private readonly cdr = inject(ChangeDetectorRef);

  status = signal<'ready' | 'redirecting' | 'completing'>('ready');
  busy = signal(false);
  errorMessage = signal('');
  callbackDeepLink = signal('');

  private returnUrl = '/courses';

  ngOnInit(): void {
    const qp = this.route.snapshot.queryParamMap;
    this.returnUrl = qp.get('returnUrl') || '/courses';
    const token = qp.get('token');

    // Step B: Back inside Greyboard Desktop App with Google ID token -> exchange & sign in!
    if (token && window.greyboardDesktop?.isProtectedDesktop) {
      this.status.set('completing');
      // Strip sensitive token from address bar/history immediately
      try {
        window.history.replaceState({}, '', '/desktop-sso');
      } catch {
        // Ignore history errors
      }

      this.authService.externalLogin(ExternalProvider.Google, token, true).subscribe({
        next: (res) => {
          if (res.statusCode === 200) {
            if (res.data.isNewUser) {
              this.router.navigate(['/complete-profile']);
            } else if (res.data.role === 'Admin') {
              this.router.navigate([this.returnUrl.startsWith('/admin') ? this.returnUrl : '/admin']);
            } else {
              const target = this.returnUrl && !this.returnUrl.startsWith('/admin') ? this.returnUrl : '/courses';
              this.router.navigateByUrl(target);
            }
          } else {
            this.errorMessage.set(res.message || 'Google sign-in failed.');
            this.status.set('ready');
            this.cdr.markForCheck();
          }
        },
        error: (err: any) => {
          this.errorMessage.set(err?.error?.message || 'Google sign-in failed. Please try again.');
          this.status.set('ready');
          this.cdr.markForCheck();
        }
      });
      return;
    }

    // Step A: Opened in external Chrome/Edge browser -> trigger Google sign-in right away
    setTimeout(() => {
      if (this.status() === 'ready' && !this.busy()) {
        void this.startGoogleSignIn();
      }
    }, 350);
  }

  async startGoogleSignIn(): Promise<void> {
    if (this.busy()) return;
    this.errorMessage.set('');
    this.busy.set(true);
    this.cdr.markForCheck();

    try {
      const token = await this.ssoService.getGoogleToken();
      const qs = new URLSearchParams({
        provider: 'Google',
        token,
        returnUrl: this.returnUrl
      });
      const deepLink = `greyboard://sso-callback?${qs.toString()}`;
      this.callbackDeepLink.set(deepLink);
      this.status.set('redirecting');
      this.busy.set(false);
      this.cdr.markForCheck();

      // Immediately hand control back to the Greyboard Desktop App
      window.location.href = deepLink;
    } catch (err: any) {
      const msg: string = err?.message ?? '';
      if (!msg.toLowerCase().includes('cancel') && !msg.toLowerCase().includes('dismiss') && !msg.toLowerCase().includes('closed')) {
        this.errorMessage.set(msg || 'Google sign-in could not be started. Click the button below to try again.');
      }
      this.busy.set(false);
      this.cdr.markForCheck();
    }
  }
}
