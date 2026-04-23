import { Injectable } from '@angular/core';
import { environment } from '../../../environments/environment';

// Declare globals injected via CDN scripts
declare const google: any;
declare const msal: any;

@Injectable({ providedIn: 'root' })
export class SsoService {

  // ── Google ──────────────────────────────────────────────────────────────────

  /**
   * Opens the Google One-Tap / popup flow and resolves with the raw ID token.
   * Requires environment.googleClientId to be set.
   */
  getGoogleToken(): Promise<string> {
    return new Promise((resolve, reject) => {
      if (typeof google === 'undefined') {
        reject(new Error('Google Identity Services SDK not loaded.'));
        return;
      }

      const client = google.accounts.oauth2.initTokenClient({
        client_id: environment.googleClientId,
        scope: 'openid email profile',
        callback: () => { /* not used for id_token flow */ },
      });

      // Use the ID-token flow instead
      google.accounts.id.initialize({
        client_id: environment.googleClientId,
        callback: (response: { credential: string }) => {
          if (response?.credential) {
            resolve(response.credential);
          } else {
            reject(new Error('Google sign-in cancelled or failed.'));
          }
        },
        auto_select: false,
        cancel_on_tap_outside: true,
      });

      google.accounts.id.prompt((notification: any) => {
        if (notification.isNotDisplayed() || notification.isSkippedMoment()) {
          // Fallback: render a hidden button and click it programmatically
          const container = document.createElement('div');
          container.style.display = 'none';
          document.body.appendChild(container);

          google.accounts.id.renderButton(container, { type: 'standard' });

          const btn = container.querySelector('div[role="button"]') as HTMLElement;
          if (btn) {
            btn.click();
          } else {
            document.body.removeChild(container);
            reject(new Error('Google sign-in could not be displayed.'));
          }
        }
      });

      // Suppress unused variable warning
      void client;
    });
  }

  // ── Microsoft ───────────────────────────────────────────────────────────────

  private msalInstance: any = null;

  private getMsalInstance(): any {
    if (!this.msalInstance) {
      if (typeof msal === 'undefined') {
        throw new Error('MSAL SDK not loaded.');
      }
      this.msalInstance = new msal.PublicClientApplication({
        auth: {
          clientId: environment.microsoftClientId,
          authority: `https://login.microsoftonline.com/${environment.microsoftTenantId}`,
          redirectUri: window.location.origin,
        },
        cache: { cacheLocation: 'sessionStorage' },
      });
    }
    return this.msalInstance;
  }

  /**
   * Opens the Microsoft popup login and resolves with the raw ID token.
   * Requires environment.microsoftClientId and environment.microsoftTenantId.
   */
  async getMicrosoftToken(): Promise<string> {
    const instance = this.getMsalInstance();
    await instance.initialize();

    const result = await instance.loginPopup({
      scopes: ['openid', 'profile', 'email'],
    });

    if (result?.idToken) {
      return result.idToken;
    }
    throw new Error('Microsoft sign-in cancelled or failed.');
  }
}
