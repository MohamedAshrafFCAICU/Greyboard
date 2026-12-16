import { Component, inject, OnInit, OnDestroy, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { CourseApiService } from '../../api/course-api.service';
import { CourseStateService } from '../../services/course-state.service';
import { CourseEnrollmentItemResponse, WaitingListItemResponse, CourseInfo } from '../../models/course.model';
import { environment } from '../../../../../environments/environment';
import { AutoRefreshService } from '../../../../core/services/auto-refresh.service';
import { Subject, takeUntil } from 'rxjs';

@Component({
  selector: 'app-people',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './people.component.html',
  styleUrl: './people.component.css'
})
export class PeopleComponent implements OnInit, OnDestroy {
  private readonly route = inject(ActivatedRoute);
  private readonly courseApi = inject(CourseApiService);
  private readonly courseState = inject(CourseStateService);
  private readonly autoRefresh = inject(AutoRefreshService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  course: CourseInfo | null = null;

  instructors: CourseEnrollmentItemResponse[] = [];
  students: CourseEnrollmentItemResponse[] = [];
  waitlist: WaitingListItemResponse[] = [];

  // Counts from backend
  studentsCount = 0;
  instructorsCount = 0;
  waitlistCount = 0;

  instructorsExpanded = true;
  waitlistExpanded = true;
  studentsExpanded = true;

  isLoading = false;
  error: string | null = null;

  // Multi-select functionality (only for waitlist)
  selectedWaitlist = new Set<string>();

  // Selection mode toggle (only for waitlist)
  waitlistSelectionMode = false;

  // Confirmation dialog
  showConfirmDialog = false;
  confirmDialogTitle = '';
  confirmDialogMessage = '';
  memberToRemove: CourseEnrollmentItemResponse | null = null;

  // Assign instructor dialog
  showAssignDialog = false;
  studentToPromote: CourseEnrollmentItemResponse | null = null;

  // Reset student device dialog
  showResetDeviceDialog = false;
  studentToResetDevice: CourseEnrollmentItemResponse | null = null;
  resetDeviceSubmitting = false;
  resetDeviceNotice: string | null = null;

  // Bulk action dialog
  showBulkActionDialog = false;
  bulkActionTitle = '';
  bulkActionMessage = '';
  bulkActionType: 'accept' | 'reject' | 'remove' | 'assign' | null = null;
  bulkActionTarget: 'instructors' | 'students' | 'waitlist' | null = null;

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') || '';

    this.courseState.course$.pipe(takeUntil(this.destroy$)).subscribe(course => {
      this.course = course;
      if (this.course && this.courseId && this.course.allowWaitlist) {
        this.loadWaitlist();
      }
      this.cdr.markForCheck();
    });

    if (this.courseId) {
      this.loadEnrollments();
    }

    this.autoRefresh.refresh$
      .pipe(takeUntil(this.destroy$))
      .subscribe(url => {
        if (url.includes('/people') && this.courseId) {
          this.loadEnrollmentsSilent();
          if (this.course?.allowWaitlist) {
            this.loadWaitlistSilent();
          }
        }
      });
  }

  loadEnrollments(): void {
    this.isLoading = true;
    this.courseApi.getCourseEnrollments(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Use backend-provided student count
          this.studentsCount = response.data.numberOfStudents;

          // Filter enrollments by role
          this.instructors = response.data.enrollments.filter(e => e.role === 'Instructor');
          this.students = response.data.enrollments.filter(e => e.role === 'Student');

          // Compute instructor count from filtered array
          this.instructorsCount = this.instructors.length;
        }
        this.isLoading = false;
        this.cdr.markForCheck();
      },
      error: () => {
        this.error = 'Failed to load enrollments';
        this.isLoading = false;
        this.cdr.markForCheck();
      }
    });
  }

  loadWaitlist(): void {
    // Always try to load waitlist, let the backend handle the validation
    this.courseApi.getWaitingList(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.waitlist = response.data.pendingRequests;
          this.waitlistCount = this.waitlist.length;
          this.cdr.markForCheck();
        }
      },
      error: () => {
        console.log('Waitlist not available or not enabled');
      }
    });
  }

  loadEnrollmentsSilent(): void {
    this.courseApi.getCourseEnrollments(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.studentsCount = response.data.numberOfStudents;
          this.instructors = response.data.enrollments.filter(e => e.role === 'Instructor');
          this.students = response.data.enrollments.filter(e => e.role === 'Student');
          this.instructorsCount = this.instructors.length;
          this.cdr.markForCheck();
        }
      }
    });
  }

  loadWaitlistSilent(): void {
    this.courseApi.getWaitingList(this.courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.waitlist = response.data.pendingRequests;
          this.waitlistCount = this.waitlist.length;
          this.cdr.markForCheck();
        }
      },
      error: (err) => {
        console.warn('Silent waitlist fetch failed', err);
      }
    });
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  getInitials(firstName: string, lastName: string): string {
    return `${firstName.charAt(0)}${lastName.charAt(0)}`.toUpperCase();
  }

  getProfileImageUrl(url: string | null): string {
    if (!url) return '';
    // If URL already starts with http:// or https://, return as is
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    const cleanUrl = url.startsWith('/') ? url.substring(1) : url;
    return `${environment.apiUrl.replace('/api', '')}/${cleanUrl}`;
  }


  toggleWaitlistSelectionMode(): void {
    this.waitlistSelectionMode = !this.waitlistSelectionMode;
    if (this.waitlistSelectionMode) {
      this.waitlistExpanded = true;
    } else {
      this.selectedWaitlist.clear();
    }
  }


  toggleWaitlistSelection(userId: string): void {
    if (this.selectedWaitlist.has(userId)) {
      this.selectedWaitlist.delete(userId);
    } else {
      this.selectedWaitlist.add(userId);
    }
  }

  toggleSelectAllWaitlist(): void {
    if (this.selectedWaitlist.size === this.waitlist.length) {
      this.selectedWaitlist.clear();
    } else {
      this.waitlist.forEach(w => this.selectedWaitlist.add(w.userId));
    }
  }


  confirmBulkAccept(): void {
    const count = this.selectedWaitlist.size;
    this.bulkActionTitle = 'Accept Selected Requests';
    this.bulkActionMessage = `Are you sure you want to accept ${count} enrollment request${count > 1 ? 's' : ''}?`;
    this.bulkActionType = 'accept';
    this.bulkActionTarget = 'waitlist';
    this.showBulkActionDialog = true;
  }

  confirmBulkReject(): void {
    const count = this.selectedWaitlist.size;
    this.bulkActionTitle = 'Reject Selected Requests';
    this.bulkActionMessage = `Are you sure you want to reject ${count} enrollment request${count > 1 ? 's' : ''}?`;
    this.bulkActionType = 'reject';
    this.bulkActionTarget = 'waitlist';
    this.showBulkActionDialog = true;
  }

  executeBulkAction(): void {
    if (!this.bulkActionType || !this.bulkActionTarget) return;

    if (this.bulkActionType === 'accept' || this.bulkActionType === 'reject') {
      this.executeBulkWaitlistAction();
    }
  }

  executeBulkWaitlistAction(): void {
    const userIds = Array.from(this.selectedWaitlist);
    const response = this.bulkActionType === 'accept' ? 1 : 0;

    this.courseApi.respondToEnrollmentsBulk(this.courseId, {
      enrollmentUserIds: userIds,
      response: response as 0 | 1
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.loadWaitlist();
        this.selectedWaitlist.clear();
        this.closeBulkActionDialog();
        this.waitlistSelectionMode = false;
        // Refresh course info to update student count
        this.courseState.loadCourse(this.courseId);
      },
      error: () => {
        this.closeBulkActionDialog();
      }
    });
  }

  closeBulkActionDialog(): void {
    this.showBulkActionDialog = false;
    this.bulkActionTitle = '';
    this.bulkActionMessage = '';
    this.bulkActionType = null;
    this.bulkActionTarget = null;
  }



  acceptEnrollment(userId: string): void {
    this.courseApi.respondToEnrollment(this.courseId, {
      enrollmentUserId: userId,
      response: 1
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.loadWaitlist();
        // Refresh course info to update student count
        this.courseState.loadCourse(this.courseId);
      },
      error: () => {
        // Handle error silently or show a toast notification
      }
    });
  }

  rejectEnrollment(userId: string): void {
    this.courseApi.respondToEnrollment(this.courseId, {
      enrollmentUserId: userId,
      response: 0
    }).subscribe({
      next: () => {
        this.loadWaitlist();
      },
      error: () => {
        // Handle error silently or show a toast notification
      }
    });
  }

  assignInstructor(userId: string): void {
    if (confirm('Are you sure you want to promote this student to instructor?')) {
      this.courseApi.manageEnrollment(this.courseId, {
        enrollmentUserId: userId,
        action: 1
      }).subscribe({
        next: () => {
          this.loadEnrollments();
        },
        error: () => {
          // Handle error silently or show a toast notification
        }
      });
    }
  }

  confirmAssignInstructor(student: CourseEnrollmentItemResponse): void {
    this.studentToPromote = student;
    this.showAssignDialog = true;
  }

  executeAssignInstructor(): void {
    if (!this.studentToPromote) return;

    this.courseApi.manageEnrollment(this.courseId, {
      enrollmentUserId: this.studentToPromote.userId,
      action: 1
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.closeAssignDialog();
        // Refresh course info to update student count
        this.courseState.loadCourse(this.courseId);
      },
      error: () => {
        this.closeAssignDialog();
      }
    });
  }

  closeAssignDialog(): void {
    this.showAssignDialog = false;
    this.studentToPromote = null;
  }

  confirmResetDevice(student: CourseEnrollmentItemResponse): void {
    this.studentToResetDevice = student;
    this.showResetDeviceDialog = true;
    this.cdr.markForCheck();
  }

  closeResetDeviceDialog(): void {
    if (this.resetDeviceSubmitting) return;
    this.showResetDeviceDialog = false;
    this.studentToResetDevice = null;
    this.cdr.markForCheck();
  }

  executeResetDevice(): void {
    if (!this.studentToResetDevice || this.resetDeviceSubmitting) return;

    this.resetDeviceSubmitting = true;
    const studentName = `${this.studentToResetDevice.firstName} ${this.studentToResetDevice.lastName}`.trim();
    this.cdr.markForCheck();

    this.courseApi.resetStudentDevice(this.courseId, this.studentToResetDevice.userId).subscribe({
      next: () => {
        this.resetDeviceSubmitting = false;
        this.showResetDeviceDialog = false;
        this.studentToResetDevice = null;
        this.resetDeviceNotice = `Bound device reset for ${studentName}. Their next sign-in device will be bound automatically.`;
        this.loadEnrollmentsSilent();
        setTimeout(() => {
          this.resetDeviceNotice = null;
          this.cdr.markForCheck();
        }, 4500);
        this.cdr.markForCheck();
      },
      error: () => {
        this.resetDeviceSubmitting = false;
        this.showResetDeviceDialog = false;
        this.studentToResetDevice = null;
        this.cdr.markForCheck();
      }
    });
  }

  confirmRemoveMember(member: CourseEnrollmentItemResponse): void {
    this.memberToRemove = member;

    if (member.role === 'Instructor') {
      this.confirmDialogTitle = 'Remove Instructor';
      this.confirmDialogMessage = 'Are you sure you want to remove this instructor from the course?';
    } else {
      this.confirmDialogTitle = 'Remove Student';
      this.confirmDialogMessage = 'Are you sure you want to remove this student from the course?';
    }

    this.showConfirmDialog = true;
  }

  executeRemoveMember(): void {
    if (!this.memberToRemove) return;

    this.courseApi.manageEnrollment(this.courseId, {
      enrollmentUserId: this.memberToRemove.userId,
      action: 0
    }).subscribe({
      next: () => {
        this.loadEnrollments();
        this.closeConfirmDialog();
        // Refresh course info to update student count
        this.courseState.loadCourse(this.courseId);
      },
      error: () => {
        this.closeConfirmDialog();
      }
    });
  }

  closeConfirmDialog(): void {
    this.showConfirmDialog = false;
    this.confirmDialogTitle = '';
    this.confirmDialogMessage = '';
    this.memberToRemove = null;
  }

  removeMember(userId: string, role: string): void {
    if (confirm(`Are you sure you want to remove this ${role.toLowerCase()}?`)) {
      this.courseApi.manageEnrollment(this.courseId, {
        enrollmentUserId: userId,
        action: 0
      }).subscribe({
        next: () => {
          this.loadEnrollments();
        },
        error: () => {
          // Handle error silently or show a toast notification
        }
      });
    }
  }

  isCreator(): boolean {
    return this.course?.userRole === 'Creator';
  }

  isCreatorOrInstructor(): boolean {
    return this.course?.userRole === 'Creator' || this.course?.userRole === 'Instructor';
  }
}
