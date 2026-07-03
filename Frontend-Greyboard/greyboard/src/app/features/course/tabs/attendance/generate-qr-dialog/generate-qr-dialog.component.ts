import {
  Component, Input, Output, EventEmitter, OnInit, OnDestroy, AfterViewInit,
  ElementRef, inject, signal, ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, ValidatorFn, AbstractControl, ValidationErrors } from '@angular/forms';
import { Subject, takeUntil } from 'rxjs';

import { GenerateQRCodeRequest } from '../../../models/attendance.model';

/**
 * GenerateQRDialogComponent
 *
 * A standalone modal dialog used by instructors to generate a QR code for
 * an attendance topic.  The parent component supplies the list of already-
 * existing topic names so the dialog can decide whether the "points" field
 * is required (new topic) or optional (existing topic).
 *
 * Events:
 *   - submitRequest  – emits the validated GenerateQRCodeRequest payload
 *   - closeDialog    – emits when the user clicks Cancel or the × button
 */
@Component({
  selector: 'app-generate-qr-dialog',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './generate-qr-dialog.component.html',
  styleUrl: './generate-qr-dialog.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class GenerateQRDialogComponent implements OnInit, AfterViewInit, OnDestroy {

  /** List of topic names that already exist in this course. */
  @Input() existingTopicNames: string[] = [];

  /** Optional initial topic name (used when regenerating a QR for the same topic). */
  @Input() initialTopicName: string | null = null;

  /** When true, the submit button shows a spinner and is disabled. Set by parent. */
  @Input() set submittingState(val: boolean) { this.submitting.set(val); }

  /** Error message to display (e.g. API error). Set by parent. */
  @Input() set errorMessage(val: string) { this.error.set(val); }

  /** Emits the validated request payload when the instructor submits the form. */
  @Output() submitRequest = new EventEmitter<GenerateQRCodeRequest>();

  /** Emits when the dialog should be closed. */
  @Output() closeDialog = new EventEmitter<void>();

  private readonly fb = inject(FormBuilder);
  private readonly el = inject(ElementRef);
  private readonly destroy$ = new Subject<void>();

  form!: FormGroup;

  /** True while the parent is processing the request. */
  submitting = signal(false);

  /** Error message received from the parent (API error). */
  error = signal('');

  /** Element that had focus before the dialog opened, for restoration on close. */
  private previouslyFocusedElement: HTMLElement | null = null;

  ngOnInit(): void {
    this.form = this.fb.group({
      topicName:                [this.initialTopicName ?? '', [Validators.required, Validators.maxLength(100)]],
      durationInMinutes:        [null, [Validators.required, Validators.min(1), Validators.max(1440), integerValidator()]],
      expectedNumberOfStudents: [null, [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
      points:                   [null]
    });

    // Recompute points validators whenever the topic name changes
    this.form.get('topicName')!.valueChanges
      .pipe(takeUntil(this.destroy$))
      .subscribe(() => this.updatePointsValidator());

    // Run once so the initial value is respected
    this.updatePointsValidator();
  }

  ngAfterViewInit(): void {
    // Save the currently focused element to restore on close
    this.previouslyFocusedElement = document.activeElement as HTMLElement;
    // Move focus to the first focusable element inside the dialog
    const firstFocusable = this.el.nativeElement.querySelector(
      'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
    ) as HTMLElement | null;
    firstFocusable?.focus();
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
    // Restore focus to the element that was focused before the dialog opened
    this.previouslyFocusedElement?.focus();
  }

  // ── Keyboard trap ──────────────────────────────────────────────

  /** Traps focus within the dialog when Tab is pressed. */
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

  // ── Helpers ────────────────────────────────────────────────────

  /** Returns true when the entered topic name is not in the existing-topics list. */
  isNewTopic(): boolean {
    const name = this.form.get('topicName')?.value?.trim() ?? '';
    return name.length > 0 && !this.existingTopicNames.includes(name);
  }

  /** Convenience getter for template access to form controls. */
  get f() { return this.form.controls; }

  // ── Validation ─────────────────────────────────────────────────

  private updatePointsValidator(): void {
    const pointsCtrl = this.form.get('points')!;

    if (this.isNewTopic()) {
      pointsCtrl.setValidators([Validators.required, Validators.min(0.01), Validators.max(100)]);
    } else {
      pointsCtrl.clearValidators();
      pointsCtrl.setValue(null, { emitEvent: false });
    }
    pointsCtrl.updateValueAndValidity({ emitEvent: false });
  }

  // ── Actions ────────────────────────────────────────────────────

  onSubmit(): void {
    this.updatePointsValidator();
    this.form.markAllAsTouched();

    if (this.form.invalid) return;

    const v = this.form.value;
    const request: GenerateQRCodeRequest = {
      topicName:                (v.topicName as string).trim(),
      durationInMinutes:        Number(v.durationInMinutes),
      expectedNumberOfStudents: Number(v.expectedNumberOfStudents),
      ...(this.isNewTopic() ? { points: Number(v.points) } : {})
    };

    this.submitRequest.emit(request);
  }

  onClose(): void {
    this.closeDialog.emit();
  }
}

function integerValidator(): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const v = control.value;
    if (v === null || v === '' || v === undefined) return null;
    return Number.isInteger(Number(v)) ? null : { notInteger: true };
  };
}
