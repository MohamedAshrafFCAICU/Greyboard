import { Component, Input, Output, EventEmitter, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'app-error-banner',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    @if (error) {
      <div class="error-banner">
        <div class="error-icon">
          <i class="fa-solid fa-circle-exclamation"></i>
        </div>
        <div class="error-message">{{ error }}</div>
        @if (showRetry) {
          <button type="button" class="retry-btn" (click)="retry.emit()">
            <i class="fa-solid fa-rotate-right me-1"></i> Retry
          </button>
        }
      </div>
    }
  `,
  styleUrls: ['./error-banner.component.css']
})
export class ErrorBannerComponent {
  @Input() error = '';
  @Input() showRetry = false;
  @Output() retry = new EventEmitter<void>();
}
