import { Component, Input, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'app-loading-spinner',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    <div class="spinner-wrapper" [class.spinner-compact]="compact">
      <div class="spinner-icon">
        <i class="fa-solid fa-spinner fa-spin"></i>
      </div>
      @if (message) {
        <span class="spinner-message">{{ message }}</span>
      }
    </div>
  `,
  styleUrls: ['./loading-spinner.component.css']
})
export class LoadingSpinnerComponent {
  @Input() message = 'Loading...';
  @Input() compact = false;
}
