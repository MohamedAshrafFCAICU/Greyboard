import { Component, OnInit, OnDestroy, inject, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Subscription } from 'rxjs';
import { AdminStateService } from '../../services/admin-state.service';
import { 
  AdminCourseListItem, 
  AdminCoursesQueryParams, 
  PaginatedResult, 
  CourseStatus, 
  CourseVisibility 
} from '../../models/admin.models';

@Component({
  selector: 'app-course-oversight',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './course-oversight.component.html',
  styleUrl: './course-oversight.component.css'
})
export class CourseOversightComponent implements OnInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);
  private subscriptions = new Subscription();

  // State bindings
  coursesResult: PaginatedResult<AdminCourseListItem> | null = null;
  loading = false;
  error = '';

  // Filter Bindings
  searchQuery = '';
  selectedStatus = '';
  selectedVisibility = '';
  creatorQuery = '';
  selectedSortBy = '';

  // Pagination
  pageIndex = 1;
  pageSize = 5;

  // Modals Visibility
  showTransferModal = false;
  activeCourse: AdminCourseListItem | null = null;
  newOwnerId = '';

  // Custom Modal dialog properties
  confirmModal = {
    show: false,
    title: '',
    message: '',
    isDanger: false,
    onConfirm: () => {}
  };

  alertModal = {
    show: false,
    title: '',
    message: ''
  };

  private searchTimeout: any;

  ngOnInit(): void {
    this.subscriptions.add(
      this.state.loading$.subscribe(l => {
        this.loading = l;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.courses$.subscribe(res => {
        this.coursesResult = res;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.error$.subscribe(e => {
        this.error = e;
        this.cdr.markForCheck();
      })
    );

    this.loadCoursesList();
  }

  ngOnDestroy(): void {
    this.subscriptions.unsubscribe();
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
  }

  // Custom Dialog helper methods
  openConfirm(title: string, message: string, isDanger: boolean, onConfirm: () => void): void {
    this.confirmModal = {
      show: true,
      title,
      message,
      isDanger,
      onConfirm
    };
  }

  closeConfirm(): void {
    this.confirmModal.show = false;
  }

  executeConfirm(): void {
    this.confirmModal.onConfirm();
    this.closeConfirm();
  }

  openAlert(title: string, message: string): void {
    this.alertModal = {
      show: true,
      title,
      message
    };
  }

  closeAlert(): void {
    this.alertModal.show = false;
  }

  // Load course records with active filters
  loadCoursesList(): void {
    const query: AdminCoursesQueryParams = {
      pageIndex: this.pageIndex,
      pageSize: this.pageSize
    };

    if (this.searchQuery.trim()) {
      query.search = this.searchQuery.trim();
    }
    if (this.selectedStatus) {
      query.status = this.selectedStatus as CourseStatus;
    }
    if (this.selectedVisibility) {
      query.visibility = this.selectedVisibility as CourseVisibility;
    }
    if (this.creatorQuery.trim()) {
      query.creatorId = this.creatorQuery.trim();
    }
    if (this.selectedSortBy) {
      switch (this.selectedSortBy) {
        case 'name':
          query.sortBy = 'name';
          break;
        case 'enrollment':
          query.sortBy = 'enrollment';
          break;
        case 'createdon':
        default:
          query.sortBy = 'createdon';
          break;
      }
    }

    this.state.loadCourses(query);
  }

  onFilterChange(): void {
    this.pageIndex = 1;
    this.loadCoursesList();
  }

  onSearchInput(): void {
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
    this.searchTimeout = setTimeout(() => {
      this.onFilterChange();
    }, 400);
  }

  // Toggle active/archived status
  toggleCourseStatus(course: AdminCourseListItem): void {
    if (course.status === 'Active') {
      this.openConfirm(
        'Archive Course',
        `Are you sure you want to archive course "${course.courseName}"? Students/instructors will have read-only access.`,
        true,
        () => {
          this.state.archiveCourse(course.id,
            () => {
              this.loadCoursesList();
            },
            (err) => {
              this.openAlert('Error', err?.error?.message || 'Failed to archive course.');
            }
          );
        }
      );
    } else {
      this.openConfirm(
        'Activate Course',
        `Reactivate course "${course.courseName}"?`,
        false,
        () => {
          this.state.activateCourse(course.id,
            () => {
              this.loadCoursesList();
            },
            (err) => {
              this.openAlert('Error', err?.error?.message || 'Failed to reactivate course.');
            }
          );
        }
      );
    }
  }

  // Transfer Ownership
  openTransferModal(course: AdminCourseListItem): void {
    this.activeCourse = course;
    this.newOwnerId = '';
    this.showTransferModal = true;
  }

  closeTransferModal(): void {
    this.showTransferModal = false;
    this.activeCourse = null;
  }

  submitTransfer(): void {
    if (!this.activeCourse) return;
    if (!this.newOwnerId.trim()) {
      this.openAlert('Validation Error', 'Please enter a valid Instructor ID.');
      return;
    }

    this.state.transferCourse(
      this.activeCourse.id,
      { newOwnerId: this.newOwnerId.trim() },
      () => {
        this.openAlert('Success', 'Course ownership transferred successfully.');
        this.closeTransferModal();
        this.loadCoursesList();
      },
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to transfer course ownership. Make sure the ID belongs to an Instructor.');
      }
    );
  }

  // Delete Course
  triggerDeleteCourse(course: AdminCourseListItem): void {
    this.openConfirm(
      'Delete Course',
      `WARNING: Are you absolutely sure you want to delete "${course.courseName}"? This will permanently delete all materials, assignments, student submissions, and grades. This action cannot be undone.`,
      true,
      () => {
        this.state.deleteCourse(course.id,
          () => {
            this.loadCoursesList();
          },
          (err) => {
            this.openAlert('Error', err?.error?.message || 'Failed to delete course.');
          }
        );
      }
    );
  }

  // Pagination details
  get totalCount(): number {
    return this.coursesResult?.totalCount ?? 0;
  }

  get totalPages(): number {
    return this.coursesResult?.totalPages ?? 1;
  }

  get startRange(): number {
    if (this.totalCount === 0) return 0;
    return (this.pageIndex - 1) * this.pageSize + 1;
  }

  get endRange(): number {
    const end = this.pageIndex * this.pageSize;
    return end > this.totalCount ? this.totalCount : end;
  }

  nextPage(): void {
    if (this.pageIndex < this.totalPages) {
      this.pageIndex++;
      this.loadCoursesList();
    }
  }

  prevPage(): void {
    if (this.pageIndex > 1) {
      this.pageIndex--;
      this.loadCoursesList();
    }
  }
}
