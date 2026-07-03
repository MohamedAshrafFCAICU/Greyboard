import { Component, Input, Output, EventEmitter, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'app-empty-state',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    <div class="empty-state-wrapper">
      <div class="empty-icon">
        <i class="fa-solid" [ngClass]="icon"></i>
      </div>
      <h3 class="empty-title">{{ title }}</h3>
      @if (description) {
        <p class="empty-description">{{ description }}</p>
      }
      @if (actionText) {
        <button type="button" class="empty-action-btn" (click)="action.emit()">
          {{ actionText }}
        </button>
      }
    </div>
  `,
  styleUrls: ['./empty-state.component.css']
})
export class EmptyStateComponent {
  @Input() icon = 'fa-inbox';
  @Input() title = 'No items found';
  @Input() description = '';
  @Input() actionText = '';

  @Output() action = new EventEmitter<void>();
}
