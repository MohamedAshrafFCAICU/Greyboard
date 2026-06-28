import {
  Component,
  Input,
  Output,
  EventEmitter,
  OnInit,
  AfterViewInit,
  OnDestroy,
  ElementRef,
  inject,
  signal,
  ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { QRCodeModule } from 'angularx-qrcode';

import { QRCodeGenerationResponse } from '../../../models/attendance.model';

/**
 * QRCodeDisplayComponent
 *
 * Displays a generated QR code alongside its metadata:
 *   - The scannable QR image (via angularx-qrcode)
 *   - Topic name
 *   - 8-character generated code
 *   - Absolute expiration date/time
 *   - Live countdown timer showing remaining validity
 *   - "Generate New Code" button once the code has expired
 *
 * Events:
 *   - regenerateQR  – emits when the instructor requests a new code for the same topic
 *   - closeDisplay  – emits when the dialog should be closed
 *
 * Requirements: 1.5, 9.1, 9.2, 9.3, 9.4
 */
@Component({
  selector: 'app-qr-code-display',
  standalone: true,
  imports: [CommonModule, QRCodeModule],
  templateUrl: './qr-code-display.component.html',
  styleUrl: './qr-code-display.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class QRCodeDisplayComponent implements OnInit, AfterViewInit, OnDestroy {

  /** The QR code response data from the backend. */
  @Input({ required: true }) qrCodeData!: QRCodeGenerationResponse;

  /** Emits when the instructor wants to regenerate a QR code for the same topic. */
  @Output() regenerateQR = new EventEmitter<void>();

  /** Emits when the display should be closed. */
  @Output() closeDisplay = new EventEmitter<void>();

  /** Human-readable countdown string, e.g. "04:32" or "01:12:05". */
  readonly countdownText = signal('');

  /** True when the QR code's expiration time has passed. */
  readonly isExpired = signal(false);

  private intervalId: ReturnType<typeof setInterval> | null = null;
  private previouslyFocusedElement: HTMLElement | null = null;

  private readonly el = inject(ElementRef);

  // ── Lifecycle ─────────────────────────────────────────────────

  ngOnInit(): void {
    this.updateCountdown();
    this.intervalId = setInterval(() => this.updateCountdown(), 1000);
  }

  ngAfterViewInit(): void {
    this.previouslyFocusedElement = document.activeElement as HTMLElement;
    const firstFocusable = this.el.nativeElement.querySelector(
      'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
    ) as HTMLElement | null;
    firstFocusable?.focus();
  }

  ngOnDestroy(): void {
    this.clearInterval();
    this.previouslyFocusedElement?.focus();
  }

  // ── Keyboard trap ─────────────────────────────────────────────

  onKeyDown(event: KeyboardEvent): void {
    if (event.key === 'Escape') {
      this.onClose();
      return;
    }
    if (event.key !== 'Tab') return;

    const focusable = Array.from(
      this.el.nativeElement.querySelectorAll(
        'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
      )
    ) as HTMLElement[];

    if (focusable.length === 0) return;

    const first = focusable[0];
    const last  = focusable[focusable.length - 1];

    if (event.shiftKey) {
      if (document.activeElement === first) {
        event.preventDefault();
        last.focus();
      }
    } else {
      if (document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    }
  }

  // ── Countdown ─────────────────────────────────────────────────

  /** Recalculates and sets the countdown signal based on expiresAt. */
  updateCountdown(): void {
    const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(this.qrCodeData.expiresAt) ? this.qrCodeData.expiresAt : this.qrCodeData.expiresAt + 'Z';
    const remaining = new Date(norm).getTime() - Date.now();

    if (remaining <= 0) {
      this.countdownText.set('Expired');
      this.isExpired.set(true);
      this.clearInterval();
      return;
    }

    this.isExpired.set(false);
    this.countdownText.set(this.formatTime(Math.floor(remaining / 1000)));
  }

  /**
   * Formats a duration in seconds as HH:MM:SS (hours omitted when zero).
   * e.g. formatTime(90) → "01:30"
   *      formatTime(3661) → "01:01:01"
   */
  formatTime(totalSeconds: number): string {
    const h = Math.floor(totalSeconds / 3600);
    const m = Math.floor((totalSeconds % 3600) / 60);
    const s = totalSeconds % 60;
    const pad = (n: number) => String(n).padStart(2, '0');
    return h > 0 ? `${pad(h)}:${pad(m)}:${pad(s)}` : `${pad(m)}:${pad(s)}`;
  }

  /** Formats an ISO 8601 string for display, e.g. "Jun 21, 2026, 10:45:00 AM". */
  formatExpiry(iso: string): string {
    try {
      const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(iso) ? iso : iso + 'Z';
      return new Date(normalized).toLocaleString(undefined, {
        year: 'numeric', month: 'short', day: 'numeric',
        hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: true
      });
    } catch {
      return iso;
    }
  }

  // ── Actions ───────────────────────────────────────────────────

  onRegenerateQR(): void {
    this.regenerateQR.emit();
  }

  onClose(): void {
    this.closeDisplay.emit();
  }

  // ── Private ───────────────────────────────────────────────────

  private clearInterval(): void {
    if (this.intervalId !== null) {
      clearInterval(this.intervalId);
      this.intervalId = null;
    }
  }
}
