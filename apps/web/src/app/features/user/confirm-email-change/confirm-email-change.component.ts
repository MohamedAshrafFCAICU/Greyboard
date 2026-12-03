import { Component, inject, OnInit, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { ProfileService } from '../services/profile.service';

@Component({
  selector: 'app-confirm-email-change',
  standalone: true,
  imports: [CommonModule, RouterModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './confirm-email-change.component.html',
})
export class ConfirmEmailChangeComponent implements OnInit {
  private readonly profileService = inject(ProfileService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly cdr = inject(ChangeDetectorRef);

  status: 'loading' | 'success' | 'error' = 'loading';
  message = '';

  ngOnInit(): void {
    const code = this.route.snapshot.queryParamMap.get('code');
    if (!code) {
      this.status = 'error';
      this.message = 'Invalid or missing confirmation code.';
      return;
    }

    this.profileService.confirmNewEmail({ code }).subscribe({
      next: (res) => {
        if (res.success) {
          this.status = 'success';
          this.message = res.message || 'Your email address has been changed successfully.';
        } else {
          this.status = 'error';
          this.message = res.message || 'Confirmation failed.';
        }
        this.cdr.markForCheck();
      },
      error: (err) => {
        this.status = 'error';
        this.message = err?.error?.message || 'Invalid or expired confirmation code.';
        this.cdr.markForCheck();
      }
    });
  }

  goToProfile(): void { this.router.navigate(['/profile']); }
}
