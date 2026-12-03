import { Component, Input, Output, EventEmitter, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';

@Component({
  selector: 'app-confirm-dialog',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  template: `
    @if (isOpen) {
      <div class="modal-backdrop" (click)="onBackdropClick($event)">
        <div class="confirm-modal">
          <div class="modal-header">
            <h3 class="modal-title">
              @if (isDanger) {
                <i class="fa-solid fa-triangle-exclamation text-danger me-2"></i>
              }
              {{ title }}
            </h3>
            <button class="btn-close" (click)="cancel.emit()" aria-label="Close">
              <i class="fa-solid fa-xmark"></i>
            </button>
          </div>
          <div class="modal-body">
            <p>{{ message }}</p>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn-cancel" (click)="cancel.emit()" [disabled]="isSubmitting">
              {{ cancelText }}
            </button>
            <button
              type="button"
              class="btn-confirm"
              [class.btn-danger]="isDanger"
              (click)="confirm.emit()"
              [disabled]="isSubmitting">
              @if (isSubmitting) {
                <i class="fa-solid fa-spinner fa-spin me-2"></i>
              }
              {{ confirmText }}
            </button>
          </div>
        </div>
      </div>
    }
  `,
  styleUrls: ['./confirm-dialog.component.css']
})
export class ConfirmDialogComponent {
  @Input() isOpen = false;
  @Input() title = 'Confirm Action';
  @Input() message = 'Are you sure you want to proceed?';
  @Input() confirmText = 'Confirm';
  @Input() cancelText = 'Cancel';
  @Input() isDanger = false;
  @Input() isSubmitting = false;

  @Output() confirm = new EventEmitter<void>();
  @Output() cancel = new EventEmitter<void>();

  onBackdropClick(event: MouseEvent): void {
    if ((event.target as HTMLElement).classList.contains('modal-backdrop')) {
      this.cancel.emit();
    }
  }
}
