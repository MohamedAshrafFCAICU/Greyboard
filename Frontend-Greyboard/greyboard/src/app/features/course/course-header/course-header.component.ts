import { Component, inject, OnInit, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { CourseStateService } from '../services/course-state.service';
import { CourseApiService } from '../api/course-api.service';
import { ApiResponse, CourseInfo, UpdateCourseRequest } from '../models/course.model';
import { Observable } from 'rxjs';

@Component({
  selector: 'app-course-header',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './course-header.component.html',
  styleUrl: './course-header.component.css'
})
export class CourseHeaderComponent implements OnInit {
  private readonly courseState = inject(CourseStateService);
  private readonly courseApi = inject(CourseApiService);
  private readonly fb = inject(FormBuilder);

  course$: Observable<CourseInfo | null> = this.courseState.course$;
  course = signal<CourseInfo | null>(null);

  showInfoDialog = false;
  showSettingsDialog = false;
  showConfirmDialog = false;
  confirmDialogTitle = '';
  confirmDialogMessage = '';
  confirmDialogAction: (() => void) | null = null;
  isSubmitting = false;
  settingsForm!: FormGroup;
  fieldErrors: { field: string; message: string }[] = [];
  settingsError = '';
  
  // Cover image handling
  selectedCoverImage: File | null = null;
  coverImagePreview: string | null = null;
  
  // Collapsible sections in info dialog
  coursePolicyExpanded = false;
  gradingPolicyExpanded = false;

  ngOnInit(): void {
    this.settingsForm = this.fb.group({
      courseName: ['', Validators.required],
      courseCode: ['', Validators.required],
      description: ['', [Validators.required, Validators.maxLength(100)]],
      coverImageUrl: [''],
      maxStudents: ['', [Validators.required, Validators.min(1)]],
      specifiedDomain: [''],
      coursePolicy: [''],
      gradingPolicy: ['']
    });

    this.course$.subscribe((course: CourseInfo | null) => {
      this.course.set(course);
    });
  }

  getDescriptionCharCount(): number {
    return this.settingsForm.get('description')?.value?.length || 0;
  }

  getDescriptionCharClass(): string {
    const count = this.getDescriptionCharCount();
    if (count >= 100) return 'text-danger';
    if (count >= 80) return 'text-warning';
    return 'text-muted';
  }

  openInfoDialog(): void {
    this.showInfoDialog = true;
  }

  closeInfoDialog(): void {
    this.showInfoDialog = false;
  }

  openSettingsDialog(): void {
    const c = this.course();
    if (c) {
      this.settingsForm.patchValue({
        courseName: c.courseName,
        courseCode: c.courseCode,
        description: c.description,
        coverImageUrl: c.coverImageUrl ?? '',
        maxStudents: c.maxStudents,
        specifiedDomain: c.specifiedDomain ?? '',
        coursePolicy: c.coursePolicy ?? '',
        gradingPolicy: c.gradingPolicy ?? ''
      });
      this.coverImagePreview = c.coverImageUrl;
    }
    this.showSettingsDialog = true;
    this.selectedCoverImage = null;
    this.fieldErrors = [];
    this.settingsError = '';
  }

  closeSettingsDialog(): void {
    this.showSettingsDialog = false;
    this.settingsForm.reset();
    this.selectedCoverImage = null;
    this.coverImagePreview = null;
    this.fieldErrors = [];
    this.settingsError = '';
  }

  onCoverImageUrlChange(): void {
    const url = this.settingsForm.get('coverImageUrl')?.value;
    this.coverImagePreview = url || null;
  }

  removeCoverImage(): void {
    this.settingsForm.patchValue({ coverImageUrl: '' });
    this.coverImagePreview = null;
  }

  submitSettings(): void {
    if (this.settingsForm.invalid) {
      this.settingsForm.markAllAsTouched();
      return;
    }

    const c = this.course();
    if (!c) return;

    this.isSubmitting = true;
    this.fieldErrors = [];
    this.settingsError = '';

    const request: UpdateCourseRequest = {
      courseName: this.settingsForm.value.courseName as string,
      courseCode: this.settingsForm.value.courseCode as string,
      description: this.settingsForm.value.description as string,
      coverImageUrl: (this.settingsForm.value.coverImageUrl as string) || null,
      visibility: 1,
      maxStudents: this.settingsForm.value.maxStudents as number,
      allowWaitlist: false,
      specifiedDomain: (this.settingsForm.value.specifiedDomain as string) || null,
      idGenType: 0,
      coursePolicy: (this.settingsForm.value.coursePolicy as string) || null,
      gradingPolicy: (this.settingsForm.value.gradingPolicy as string) || null
    };

    this.courseApi.updateCourse(c.courseId, request).subscribe({
      next: (response: ApiResponse<CourseInfo>) => {
        this.isSubmitting = false;
        if (response.success && response.data) {
          this.courseState.updateCourseState(response.data);
          this.closeSettingsDialog();
        }
      },
      error: (err: { error?: { errors?: { field: string; message: string }[]; message?: string } }) => {
        this.isSubmitting = false;
        const body = err?.error;
        if (body?.errors?.length) {
          this.fieldErrors = body.errors;
        } else {
          this.settingsError = body?.message ?? 'Failed to update course settings.';
        }
      }
    });
  }

  getFieldError(fieldName: string): string | null {
    const error = this.fieldErrors.find(
      (e: { field: string; message: string }) => e.field.toLowerCase() === fieldName.toLowerCase()
    );
    return error ? error.message : null;
  }

  get f() {
    return this.settingsForm.controls;
  }

  confirmUnenroll(): void {
    console.log('confirmUnenroll called');
    this.confirmDialogTitle = 'Leave Course';
    this.confirmDialogMessage = 'Are you sure you want to leave this course?';
    this.confirmDialogAction = () => {
      const c = this.course();
      if (c) {
        this.courseState.leaveCourse(c.courseId);
      }
    };
    this.showConfirmDialog = true;
  }

  confirmRemoveCourse(): void {
    console.log('confirmRemoveCourse called');
    this.confirmDialogTitle = 'Delete Course';
    this.confirmDialogMessage = 'Are you sure you want to delete this course? This action cannot be undone.';
    this.confirmDialogAction = () => {
      const c = this.course();
      if (c) {
        this.courseState.deleteCourse(c.courseId);
      }
    };
    this.showConfirmDialog = true;
  }

  executeConfirmAction(): void {
    if (this.confirmDialogAction) {
      this.confirmDialogAction();
    }
    this.closeConfirmDialog();
  }

  closeConfirmDialog(): void {
    this.showConfirmDialog = false;
    this.confirmDialogTitle = '';
    this.confirmDialogMessage = '';
    this.confirmDialogAction = null;
  }
}
