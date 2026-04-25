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
  isSubmitting = false;
  settingsForm!: FormGroup;
  fieldErrors: { field: string; message: string }[] = [];
  settingsError = '';

  ngOnInit(): void {
    this.settingsForm = this.fb.group({
      courseName: ['', Validators.required],
      courseCode: ['', Validators.required],
      description: ['', Validators.required],
      maxStudents: ['', [Validators.required, Validators.min(1)]],
      specifiedDomain: [''],
      coursePolicy: [''],
      gradingPolicy: ['']
    });

    this.course$.subscribe((course: CourseInfo | null) => {
      this.course.set(course);
    });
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
        maxStudents: '',
        specifiedDomain: '',
        coursePolicy: c.coursePolicy ?? '',
        gradingPolicy: c.gradingPolicy ?? ''
      });
    }
    this.showSettingsDialog = true;
    this.fieldErrors = [];
    this.settingsError = '';
  }

  closeSettingsDialog(): void {
    this.showSettingsDialog = false;
    this.settingsForm.reset();
    this.fieldErrors = [];
    this.settingsError = '';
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
      coverImageUrl: c.coverImageUrl,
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
}
