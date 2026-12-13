import { Component, inject, OnInit, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule, ReactiveFormsModule, FormBuilder, FormGroup, Validators, ValidatorFn, AbstractControl, ValidationErrors } from '@angular/forms';
import { Router } from '@angular/router';
import { DomSanitizer, SafeStyle } from '@angular/platform-browser';
import { CourseStateService } from '../services/course-state.service';
import { CourseApiService } from '../api/course-api.service';
import { ApiResponse, CourseInfo, DeleteCourseOptions, UpdateCourseRequest } from '../models/course.model';
import { NotificationService } from '../../../shared/services/notification.service';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';

@Component({
  selector: 'app-course-header',
  standalone: true,
  imports: [CommonModule, FormsModule, ReactiveFormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './course-header.component.html',
  styleUrl: './course-header.component.css'
})
export class CourseHeaderComponent implements OnInit {
  private readonly courseState = inject(CourseStateService);
  private readonly courseApi = inject(CourseApiService);
  private readonly router = inject(Router);
  private readonly notif = inject(NotificationService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly fb = inject(FormBuilder);
  private readonly sanitizer = inject(DomSanitizer);

  course$: Observable<CourseInfo | null> = this.courseState.course$;
  course = signal<CourseInfo | null>(null);

  showInfoDialog = false;
  showSettingsDialog = false;
  showConfirmDialog = false;
  showRemoveCourseDialog = false;
  isRemovingCourse = false;
  removeCourseError = '';
  removeOptions: DeleteCourseOptions = this.createDefaultRemoveOptions();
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
  coverImageRemoved = false; // Track if user explicitly removed the image

  // Collapsible sections in info dialog
  coursePolicyExpanded = false;
  gradingPolicyExpanded = false;

  // Copy button state
  codeCopied = false;

  ngOnInit(): void {
    this.settingsForm = this.fb.group({
      courseName: ['', Validators.required],
      courseCode: [''],
      description: ['', Validators.maxLength(100)],
      coverImageUrl: [''],
      visibility: [1, Validators.required],
      maxStudents: ['', [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
      allowWaitlist: [false],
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

  getFullImageUrl(url: string | null): string {
    if (!url) return '';
    // If URL already starts with http:// or https://, return as is
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    const cleanUrl = url.startsWith('/') ? url.substring(1) : url;
    return `${environment.apiUrl.replace('/api', '')}/${cleanUrl}`;
  }

  getBackgroundImageStyle(url: string | null): SafeStyle {
    if (!url) return this.sanitizer.bypassSecurityTrustStyle('none');
    const fullUrl = this.getFullImageUrl(url);
    return this.sanitizer.bypassSecurityTrustStyle(`url('${fullUrl}')`);
  }

  openInfoDialog(): void {
    this.showInfoDialog = true;
    this.cdr.markForCheck();
  }

  closeInfoDialog(): void {
    this.showInfoDialog = false;
    this.cdr.markForCheck();
  }

  openSettingsDialog(): void {
    const c = this.course();
    if (c) {
      const isExternalUrl = c.coverImageUrl && (c.coverImageUrl.startsWith('http://') || c.coverImageUrl.startsWith('https://'));

      this.settingsForm.patchValue({
        courseName: c.courseName,
        courseCode: c.courseCode || '',
        description: c.description || '',
        coverImageUrl: isExternalUrl ? c.coverImageUrl : '',
        visibility: c.visibility,
        maxStudents: c.maxStudents || '',
        allowWaitlist: c.allowWaitlist,
        specifiedDomain: c.specifiedDomain || '',
        coursePolicy: c.coursePolicy || '',
        gradingPolicy: c.gradingPolicy || ''
      });

      // Set cover image preview if exists
      if (c.coverImageUrl) {
        this.coverImagePreview = this.getFullImageUrl(c.coverImageUrl);
        // Set input mode based on whether it's an external URL
        this.coverInputMode = isExternalUrl ? 'url' : 'file';
      } else {
        this.coverImagePreview = null;
        this.coverInputMode = 'url';
      }
    }
    this.showSettingsDialog = true;
    this.selectedCoverImage = null;
    this.coverImageRemoved = false;
    this.fieldErrors = [];
    this.settingsError = '';
    this.cdr.markForCheck();
  }

  closeSettingsDialog(): void {
    this.showSettingsDialog = false;
    this.settingsForm.reset();
    this.selectedCoverImage = null;
    this.coverImagePreview = null;
    this.coverImageRemoved = false;
    this.fieldErrors = [];
    this.settingsError = '';
    this.cdr.markForCheck();
  }

  onCoverImageUrlChange(): void {
    this.selectedCoverImage = null;
    const url = this.settingsForm.get('coverImageUrl')?.value;
    this.coverImagePreview = url || null;
    this.cdr.markForCheck();
  }

  onCoverImageSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    if (input.files && input.files[0]) {
      const file = input.files[0];

      if (!file.type.startsWith('image/')) {
        this.settingsError = 'Please select a valid image file.';
        this.cdr.markForCheck();
        return;
      }

      if (file.size > 5 * 1024 * 1024) {
        this.settingsError = 'Image size must be less than 5MB.';
        this.cdr.markForCheck();
        return;
      }

      this.selectedCoverImage = file;
      this.settingsError = '';

      this.settingsForm.patchValue({ coverImageUrl: '' });

      const reader = new FileReader();
      reader.onload = (e: ProgressEvent<FileReader>) => {
        this.coverImagePreview = e.target?.result as string;
        this.cdr.markForCheck();
      };
      reader.readAsDataURL(file);
    }
  }

  removeCoverImage(): void {
    this.settingsForm.patchValue({ coverImageUrl: '' });
    this.selectedCoverImage = null;
    this.coverImagePreview = null;
    this.coverImageRemoved = true; // Mark as explicitly removed
    this.cdr.markForCheck();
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

    // Only append optional fields if they have values
    const courseCode = this.settingsForm.value.courseCode as string;
    if (courseCode) {
      formData.append('CourseCode', courseCode);
    }

    const description = this.settingsForm.value.description as string;
    if (description) {
      formData.append('Description', description);
    }

    formData.append('Visibility', this.settingsForm.value.visibility?.toString() || '1');

    const maxStudents = this.settingsForm.value.maxStudents;
    if (maxStudents) {
      formData.append('MaxStudents', maxStudents.toString());
    }

    formData.append('AllowWaitlist', this.settingsForm.value.allowWaitlist?.toString() || 'false');

    // Handle cover image
    const coverImageUrl = this.settingsForm.value.coverImageUrl as string;
    const currentCourse = this.course();

    if (this.selectedCoverImage) {
      // New file selected - upload it
      formData.append('coverImage', this.selectedCoverImage);
    } else if (coverImageUrl) {
      // External URL provided
      formData.append('CoverImageUrl', coverImageUrl);
    } else if (this.coverImageRemoved) {
      // User explicitly removed the image - send empty string to clear it
      formData.append('CoverImageUrl', '');
    } else if (currentCourse?.coverImageUrl && !currentCourse.coverImageUrl.startsWith('http')) {
      // Keep existing uploaded file - send the current path
      formData.append('CoverImageUrl', currentCourse.coverImageUrl);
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

  copyCode(code: string): void {
    navigator.clipboard.writeText(code).then(() => {
      // Show check icon
      this.codeCopied = true;
      // Reset back to copy icon after 2 seconds
      setTimeout(() => {
        this.codeCopied = false;
      }, 2000);
    }).catch(err => {
      console.error('Failed to copy code:', err);
    });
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
    this.cdr.markForCheck();
  }

  private createDefaultRemoveOptions(): DeleteCourseOptions {
    return {
      deleteCourse: false,
      deleteAnnouncements: false,
      deleteClasswork: false,
      deleteContent: false,
      deletePeople: false,
      deleteCalendar: false,
      deleteGrades: false,
      deleteAttendance: false
    };
  }

  get hasAnyRemoveSelection(): boolean {
    const o = this.removeOptions;
    return (
      o.deleteCourse ||
      o.deleteAnnouncements ||
      o.deleteClasswork ||
      o.deleteContent ||
      o.deletePeople ||
      o.deleteCalendar ||
      o.deleteGrades ||
      o.deleteAttendance
    );
  }

  get areAllDataSectionsSelected(): boolean {
    const o = this.removeOptions;
    return (
      o.deleteAnnouncements &&
      o.deleteClasswork &&
      o.deleteContent &&
      o.deletePeople &&
      o.deleteCalendar &&
      o.deleteGrades &&
      o.deleteAttendance
    );
  }

  toggleAllDataSections(checked: boolean): void {
    this.removeOptions = {
      ...this.removeOptions,
      deleteAnnouncements: checked,
      deleteClasswork: checked,
      deleteContent: checked,
      deletePeople: checked,
      deleteCalendar: checked,
      deleteGrades: checked,
      deleteAttendance: checked
    };
    this.cdr.markForCheck();
  }

  confirmRemoveCourse(): void {
    this.removeOptions = this.createDefaultRemoveOptions();
    this.removeCourseError = '';
    this.isRemovingCourse = false;
    this.showRemoveCourseDialog = true;
    this.cdr.markForCheck();
  }

  closeRemoveCourseDialog(): void {
    if (this.isRemovingCourse) return;
    this.showRemoveCourseDialog = false;
    this.removeCourseError = '';
    this.cdr.markForCheck();
  }

  executeRemoveCourse(): void {
    const c = this.course();
    if (!c || !this.hasAnyRemoveSelection || this.isRemovingCourse) return;

    this.isRemovingCourse = true;
    this.removeCourseError = '';
    this.cdr.markForCheck();

    const options = { ...this.removeOptions };
    this.courseState.deleteCourse(
      c.courseId,
      options,
      (message, courseDeleted) => {
        this.isRemovingCourse = false;
        this.showRemoveCourseDialog = false;
        this.notif.success(message);
        if (!courseDeleted) {
          // Force active child tab to reload cleared data
          const currentUrl = this.router.url;
          this.router.navigateByUrl('/', { skipLocationChange: true }).then(() => {
            this.router.navigateByUrl(currentUrl);
          });
        }
        this.cdr.markForCheck();
      },
      (err) => {
        this.isRemovingCourse = false;
        this.removeCourseError = err?.error?.message || 'Failed to remove selected items.';
        this.cdr.markForCheck();
      }
    );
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
    this.cdr.markForCheck();
  }
}

function integerValidator(): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const v = control.value;
    if (v === null || v === '' || v === undefined) return null;
    return Number.isInteger(Number(v)) ? null : { notInteger: true };
  };
}
