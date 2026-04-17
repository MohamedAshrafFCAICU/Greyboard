import { Component, OnInit, inject } from '@angular/core';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../../core/auth/auth-service';

@Component({
  standalone: true,
  selector: 'app-confirm-email',
  imports: [CommonModule, RouterModule],
  templateUrl: './confirm-email.html',
})
export class ConfirmEmail implements OnInit {
  isLoading = true;
  isSuccess = false;
  message = '';
  countdown = 5;

  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly authService = inject(AuthService);

  ngOnInit(): void {
    const code = this.route.snapshot.queryParamMap.get('code');
    if (!code) {
      this.isLoading = false;
      this.message = 'Invalid confirmation link.';
      return;
    }

    this.authService.confirmEmail(code).subscribe({
      next: (res) => {
        this.isLoading = false;
        this.isSuccess = res.success;
        this.message = res.data.message;
        if (res.success) {
          this.startCountdown();
        }
      },
      error: (err: { error?: { message?: string } }) => {
        this.isLoading = false;
        this.isSuccess = false;
        this.message = err?.error?.message || 'Invalid or expired confirmation link.';
      }
    });
  }

  private startCountdown(): void {
    const interval = setInterval(() => {
      this.countdown--;
      if (this.countdown <= 0) {
        clearInterval(interval);
        this.router.navigate(['/login'], { queryParams: { emailConfirmed: 'true' } });
      }
    }, 1000);
  }
}
