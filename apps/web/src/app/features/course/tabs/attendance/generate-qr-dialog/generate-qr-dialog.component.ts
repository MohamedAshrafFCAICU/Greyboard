import {
  Component, Input, Output, EventEmitter, OnInit, OnDestroy, AfterViewInit,
  ElementRef, inject, signal, ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, ValidatorFn, AbstractControl, ValidationErrors } from '@angular/forms';
import { Subject, takeUntil } from 'rxjs';

import { GenerateQRCodeRequest } from '../../../models/attendance.model';


@Component({
  selector: 'app-generate-qr-dialog',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './generate-qr-dialog.component.html',
  styleUrl: './generate-qr-dialog.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class GenerateQRDialogComponent implements OnInit, AfterViewInit, OnDestroy {

  @Input() existingTopicNames: string[] = [];

  @Input() initialTopicName: string | null = null;

  @Input() set submittingState(val: boolean) { this.submitting.set(val); }

  @Input() set errorMessage(val: string) { this.error.set(val); }

  @Output() submitRequest = new EventEmitter<GenerateQRCodeRequest>();

  @Output() closeDialog = new EventEmitter<void>();

  private readonly fb = inject(FormBuilder);
  private readonly el = inject(ElementRef);
  private readonly destroy$ = new Subject<void>();

  form!: FormGroup;

  submitting = signal(false);

  error = signal('');

  private previouslyFocusedElement: HTMLElement | null = null;

  ngOnInit(): void {
    this.form = this.fb.group({
      topicName: [this.initialTopicName ?? '', [Validators.required, Validators.maxLength(100)]],
      durationInMinutes: [null, [Validators.required, Validators.min(1), Validators.max(1440), integerValidator()]],
      expectedNumberOfStudents: [null, [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
      points: [null]
    });

    this.form.get('topicName')!.valueChanges
      .pipe(takeUntil(this.destroy$))
      .subscribe(() => this.updatePointsValidator());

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


  // Returns true when the entered topic name is not in the existing-topics list.
  isNewTopic(): boolean {
    const name = this.form.get('topicName')?.value?.trim() ?? '';
    return name.length > 0 && !this.existingTopicNames.includes(name);
  }

  // Convenience getter for template access to form controls.
  get f() { return this.form.controls; }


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


  onSubmit(): void {
    this.updatePointsValidator();
    this.form.markAllAsTouched();

    if (this.form.invalid) return;

    const v = this.form.value;
    const request: GenerateQRCodeRequest = {
      topicName: (v.topicName as string).trim(),
      durationInMinutes: Number(v.durationInMinutes),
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
