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
  coverInputMode: 'file' | 'url' = 'url';
  
  // Collapsible sections in info dialog
  coursePolicyExpanded = false;
  gradingPolicyExpanded = false;

  ngOnInit(): void {
    this.settingsForm = this.fb.group({
      courseName: ['', Validators.required],
      courseCode: ['', Validators.required],
      description: ['', [Validators.required, Validators.maxLength(100)]],
      coverImageUrl: [''],
      visibility: [1, Validators.required],
      maxStudents: ['', [Validators.required, Validators.min(1)]],
      allowWaitlist: [false],
      specifiedDomain: [''],
      idGenType: [0, Validators.required],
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

  getFullImageUrl(url: string | null): string {
    if (!url) return '';
    // If URL already starts with http:// or https://, return as is
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    // Otherwise, prepend the backend URL
    return `http://localhost:5112${url}`;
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
      // Only populate URL field if it's an external URL (starts with http:// or https://)
      const isExternalUrl = c.coverImageUrl && (c.coverImageUrl.startsWith('http://') || c.coverImageUrl.startsWith('https://'));
      
      this.settingsForm.patchValue({
        courseName: c.courseName,
        courseCode: c.courseCode,
        description: c.description,
        coverImageUrl: isExternalUrl ? c.coverImageUrl : '',
        visibility: 1, // Default to Public, adjust based on your needs
        maxStudents: c.maxStudents,
        allowWaitlist: false, // Default value
        specifiedDomain: c.specifiedDomain ?? '',
        idGenType: 0, // Default value
        coursePolicy: c.coursePolicy ?? '',
        gradingPolicy: c.gradingPolicy ?? ''
      });
      this.coverImagePreview = c.coverImageUrl ? this.getFullImageUrl(c.coverImageUrl) : null;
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
    // Clear file selection when URL is entered
    this.selectedCoverImage = null;
    const url = this.settingsForm.get('coverImageUrl')?.value;
    this.coverImagePreview = url || null;
  }

  onCoverImageSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    if (input.files && input.files[0]) {
      const file = input.files[0];
      
      // Validate file type
      if (!file.type.startsWith('image/')) {
        this.settingsError = 'Please select a valid image file.';
        return;
      }
      
      // Validate file size (max 5MB)
      if (file.size > 5 * 1024 * 1024) {
        this.settingsError = 'Image size must be less than 5MB.';
        return;
      }
      
      this.selectedCoverImage = file;
      this.settingsError = '';
      
      // Clear URL input when file is selected
      this.settingsForm.patchValue({ coverImageUrl: '' });
      
      // Create preview
      const reader = new FileReader();
      reader.onload = (e: ProgressEvent<FileReader>) => {
        this.coverImagePreview = e.target?.result as string;
      };
      reader.readAsDataURL(file);
    }
  }

  removeCoverImage(): void {
    this.settingsForm.patchValue({ coverImageUrl: '' });
    this.selectedCoverImage = null;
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

    // Build FormData for multipart/form-data request
    const formData = new FormData();
    formData.append('CourseName', this.settingsForm.value.courseName as string);
    formData.append('CourseCode', this.settingsForm.value.courseCode as string);
    formData.append('Description', this.settingsForm.value.description as string);
    formData.append('Visibility', this.settingsForm.value.visibility?.toString() || '1');
    formData.append('MaxStudents', this.settingsForm.value.maxStudents?.toString() || '');
    formData.append('AllowWaitlist', this.settingsForm.value.allowWaitlist?.toString() || 'false');
    formData.append('IdGenType', this.settingsForm.value.idGenType?.toString() || '0');
    
    // Add optional fields
    const coverImageUrl = this.settingsForm.value.coverImageUrl as string;
    if (coverImageUrl) {
      formData.append('CoverImageUrl', coverImageUrl);
    }
    
    const specifiedDomain = this.settingsForm.value.specifiedDomain as string;
    if (specifiedDomain) {
      formData.append('SpecifiedDomain', specifiedDomain);
    }
    
    const coursePolicy = this.settingsForm.value.coursePolicy as string;
    if (coursePolicy) {
      formData.append('CoursePolicy', coursePolicy);
    }
    
    const gradingPolicy = this.settingsForm.value.gradingPolicy as string;
    if (gradingPolicy) {
      formData.append('GradingPolicy', gradingPolicy);
    }
    
    // Add file if selected
    if (this.selectedCoverImage) {
      formData.append('coverImage', this.selectedCoverImage);
    }

    this.courseApi.updateCourse(c.courseId, formData).subscribe({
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
