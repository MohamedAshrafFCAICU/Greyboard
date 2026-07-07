import {
  Component, Output, EventEmitter, OnInit, AfterViewInit, OnDestroy,
  ElementRef, inject, signal, ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';

/**
 * AddStudentDialogComponent
 *
 * A standalone modal dialog used by instructors to manually add a student
 * to an attendance topic by entering their course-specific student ID.
 *
 * Events:
 *   - submitRequest  – emits the validated studentIdInCourse string
 *   - closeDialog    – emits when the user clicks Cancel or the × button
 */
@Component({
  selector: 'app-add-student-dialog',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './add-student-dialog.component.html',
  styleUrl: './add-student-dialog.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class AddStudentDialogComponent implements OnInit, AfterViewInit, OnDestroy {

  /** When true, the submit button shows a spinner and is disabled. */
  submitting = signal(false);

  /** Error message to display (e.g. API error). */
  error = signal('');

  /** Emits the validated studentIdInCourse when the instructor submits. */
  @Output() submitRequest = new EventEmitter<string>();

  /** Emits when the dialog should be closed. */
  @Output() closeDialog = new EventEmitter<void>();

  private readonly fb = inject(FormBuilder);
  private readonly el = inject(ElementRef);

  form!: FormGroup;

  private previouslyFocusedElement: HTMLElement | null = null;

  ngOnInit(): void {
    this.form = this.fb.group({
      studentIdInCourse: [
        '',
        [Validators.required, Validators.pattern(/^[a-zA-Z0-9\-]+$/)]
      ]
    });
  }

  ngAfterViewInit(): void {
    this.previouslyFocusedElement = document.activeElement as HTMLElement;
    const firstFocusable = this.el.nativeElement.querySelector(
      'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])'
    ) as HTMLElement | null;
    firstFocusable?.focus();
  }

  ngOnDestroy(): void {
    this.previouslyFocusedElement?.focus();
  }

  /** Convenience getter for template access to form controls. */
  get f() { return this.form.controls; }

  /** Sets the submitting state (called by parent). */
  setSubmitting(val: boolean): void {
    this.submitting.set(val);
  }

  /** Sets the error message (called by parent). */
  setError(msg: string): void {
    this.error.set(msg);
  }

  /** Traps focus within the dialog and handles Escape key. */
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

  onSubmit(): void {
    this.form.markAllAsTouched();
    if (this.form.invalid) return;

    const studentId = (this.form.value.studentIdInCourse as string).trim();
    this.submitRequest.emit(studentId);
  }

  onClose(): void {
    this.closeDialog.emit();
  }
}
