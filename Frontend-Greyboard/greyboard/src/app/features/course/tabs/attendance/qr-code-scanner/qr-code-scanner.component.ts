import {
  Component,
  Input,
  Output,
  EventEmitter,
  OnInit,
  OnDestroy,
  ElementRef,
  signal,
  ViewChild,
  ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { BrowserMultiFormatReader, DecodeHintType, BarcodeFormat } from '@zxing/library';

import { AttendanceStateService } from '../../../services/attendance-state.service';
import { extractAttendanceError } from '../../../utils/attendance-error.util';

@Component({
  selector: 'app-qr-code-scanner',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './qr-code-scanner.component.html',
  styleUrl: './qr-code-scanner.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class QRCodeScannerComponent implements OnInit, OnDestroy {
  @Input({ required: true }) courseId!: string;
  @Output() closeScanner = new EventEmitter<void>();
  @ViewChild('videoElement') videoElement?: ElementRef<HTMLVideoElement>;

  readonly scanning = signal(true);
  readonly success = signal(false);
  readonly submitting = signal(false);
  readonly error = signal<string | null>(null);
  readonly cameraPermissionDenied = signal(false);
  readonly noCameraFound = signal(false);

  // ── Manual entry mode ──────────────────────────────────────────
  readonly manualEntryMode = signal(false);
  readonly manualCode = signal('');
  readonly manualCodeTouched = signal(false);

  private mediaStream: MediaStream | null = null;
  private codeReader: BrowserMultiFormatReader | null = null;
  private codeSent = false;
  private previouslyFocusedElement: HTMLElement | null = null;

  constructor(
    private attendanceState: AttendanceStateService,
    private el: ElementRef
  ) {}

  ngOnInit(): void {
    this.previouslyFocusedElement = document.activeElement as HTMLElement;
    this.initCamera();
  }

  ngOnDestroy(): void {
    this.stopCamera();
    this.previouslyFocusedElement?.focus();
  }

  private async initCamera(): Promise<void> {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } });
      this.mediaStream = stream;
      this.error.set(null);
      this.cameraPermissionDenied.set(false);
      this.noCameraFound.set(false);

      setTimeout(() => {
        if (this.videoElement?.nativeElement && this.mediaStream) {
          this.videoElement.nativeElement.srcObject = this.mediaStream;
          this.startScanning();
        }
      }, 100);
    } catch (err: any) {
      console.error('Camera error:', err);
      if (err.name === 'NotAllowedError') {
        this.cameraPermissionDenied.set(true);
        this.error.set('Camera access denied. Please allow camera permissions.');
      } else if (err.name === 'NotFoundError') {
        this.noCameraFound.set(true);
        this.error.set('No camera found on this device.');
      } else {
        this.error.set('Failed to access camera: ' + err.message);
      }
      this.scanning.set(false);
    }
  }

  private startScanning(): void {
    const hints = new Map();
    hints.set(DecodeHintType.POSSIBLE_FORMATS, [BarcodeFormat.QR_CODE]);
    this.codeReader = new BrowserMultiFormatReader(hints);

    const scanFrame = async () => {
      if (!this.scanning() || this.codeSent || this.manualEntryMode()) {
        if (this.scanning() && !this.manualEntryMode()) requestAnimationFrame(() => scanFrame());
        return;
      }

      if (this.videoElement?.nativeElement && this.codeReader) {
        try {
          const result = await this.codeReader.decodeFromVideoElement(this.videoElement.nativeElement);
          if (result) {
            const code = this.extractCode(result.getText());
            if (code) {
              this.codeSent = true;
              this.scanning.set(false);
              this.submitAttendance(code);
              return;
            }
          }
        } catch {
          // Decode errors are normal - just keep scanning
        }
      }

      requestAnimationFrame(() => scanFrame());
    };

    scanFrame();
  }

  private stopCamera(): void {
    this.scanning.set(false);
    if (this.mediaStream) {
      this.mediaStream.getTracks().forEach(track => track.stop());
      this.mediaStream = null;
    }
  }

  extractCode(raw: string): string | null {
    const trimmed = raw.trim();
    if (/^[A-Za-z0-9]{8}$/.test(trimmed)) {
      return trimmed;
    }
    const match = trimmed.match(/[A-Za-z0-9]{8}/);
    return match ? match[0] : null;
  }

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
    const last = focusable[focusable.length - 1];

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

  onClose(): void {
    this.stopCamera();
    this.closeScanner.emit();
  }

  // ── Manual entry ───────────────────────────────────────────────

  get manualCodeError(): string | null {
    if (!this.manualCodeTouched()) return null;
    const code = this.manualCode().trim();
    if (!code) return 'Please enter a code.';
    if (!/^[A-Za-z0-9]{8}$/.test(code)) return 'Code must be exactly 8 letters or numbers.';
    return null;
  }

  onManualCodeInput(value: string): void {
    this.manualCode.set(value);
  }

  toggleManualEntry(): void {
    const switchingToManual = !this.manualEntryMode();
    this.manualEntryMode.set(switchingToManual);
    this.error.set(null);
    this.manualCode.set('');
    this.manualCodeTouched.set(false);

    if (switchingToManual) {
      this.stopCamera();
    } else {
      this.codeSent = false;
      this.scanning.set(true);
      this.initCamera();
    }
  }

  submitManualCode(): void {
    this.manualCodeTouched.set(true);
    const code = this.manualCode().trim();
    if (!/^[A-Za-z0-9]{8}$/.test(code)) return;

    this.codeSent = true;
    this.submitAttendance(code);
  }

  private submitAttendance(code: string): void {
    this.submitting.set(true);
    this.error.set(null);

    this.attendanceState.scanQRCode(this.courseId, code).subscribe({
      next: (response) => {
        this.submitting.set(false);
        if (response.success) {
          this.success.set(true);
          setTimeout(() => this.onClose(), 2500);
        } else {
          this.codeSent = false;
          this.error.set(response.message ?? 'Failed to record attendance.');
          this.scanning.set(true);
        }
      },
      error: (err) => {
        this.submitting.set(false);
        this.codeSent = false;
        this.error.set(extractAttendanceError(err));
        this.scanning.set(true);
      }
    });
  }
}
