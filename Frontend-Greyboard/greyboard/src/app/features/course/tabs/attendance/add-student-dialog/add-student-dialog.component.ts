import {
  Component, Output, EventEmitter, OnInit, AfterViewInit, OnDestroy,
  ElementRef, inject, signal, ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';


@Component({
  selector: 'app-add-student-dialog',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './add-student-dialog.component.html',
  styleUrl: './add-student-dialog.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class AddStudentDialogComponent implements OnInit, AfterViewInit, OnDestroy {

  submitting = signal(false);

  error = signal('');

  @Output() submitRequest = new EventEmitter<string>();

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

  get f() { return this.form.controls; }

  setSubmitting(val: boolean): void {
    this.submitting.set(val);
  }

  setError(msg: string): void {
    this.error.set(msg);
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
