import { Component, inject, OnInit, Output, EventEmitter, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Subject, debounceTime, distinctUntilChanged } from 'rxjs';
import { CourseStateService } from '../../services/course-state.service';
import { CourseListItemResponse } from '../../models/course.model';

@Component({
  selector: 'app-join-course',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './join-course.component.html',
  styleUrl: '../course-dashboard.component.css'
})
export class JoinCourseComponent implements OnInit {
  private readonly courseState = inject(CourseStateService);
  private readonly cdr = inject(ChangeDetectorRef);

  @Output() joinSuccess = new EventEmitter<void>();

  // Join card hover
  joinCardHovered = signal(false);

  // Join Course modal
  showJoinModal = signal(false);
  publicCourses = signal<CourseListItemResponse[]>([]);
  publicCoursesLoading = signal(false);
  browseSearchQuery = signal('');
  private browseSearchSubject = new Subject<string>();

  // Pagination
  currentPage = signal(1);
  pageSize = signal(10);
  totalCount = signal(0);
  totalPages = signal(0);

  // Entry code popup (browse flow)
  showEntryCodeModal = signal(false);
  selectedPublicCourse = signal<CourseListItemResponse | null>(null);
  entryCode = signal('');
  joinError = signal('');
  isJoining = signal(false);

  // Join by code (top input in join modal)
  joinByCodeValue = signal('');
  joinByCodeError = signal('');
  isJoiningByCode = signal(false);

  // Student ID prompt
  showStudentIdModal = signal(false);
  studentIdValue = signal('');
  studentIdError = signal('');
  isSubmittingStudentId = signal(false);
  pendingJoinCode = signal('');
  pendingJoinCourseId = signal('');

  // Waitlist notification
  showWaitlistModal = signal(false);
  waitlistCourseName = signal('');

  ngOnInit(): void {
    this.courseState.publicCourses$.subscribe(res => {
      this.publicCourses.set(res?.items ?? []);
      this.totalCount.set(res?.totalCount ?? 0);
      this.totalPages.set(res?.totalPages ?? 0);
      this.publicCoursesLoading.set(false);
    });

    this.browseSearchSubject.pipe(debounceTime(350), distinctUntilChanged()).subscribe(query => {
      this.publicCoursesLoading.set(true);
      this.courseState.loadPublicCourses({
        search: query.trim() || undefined,
        pageIndex: 1,
        pageSize: this.pageSize()
      });
    });
  }

  openJoinModal(): void {
    this.browseSearchQuery.set('');
    this.currentPage.set(1);
    this.publicCoursesLoading.set(true);
    this.showJoinModal.set(true);
    this.courseState.loadPublicCourses({ pageIndex: 1, pageSize: this.pageSize() });
  }

  closeJoinModal(): void {
    this.showJoinModal.set(false);
  }

  onBrowseSearch(event: Event): void {
    const q = (event.target as HTMLInputElement).value;
    this.browseSearchQuery.set(q);
    this.currentPage.set(1);
    this.browseSearchSubject.next(q);
  }

  goToPage(page: number): void {
    if (page < 1 || page > this.totalPages()) return;
    this.currentPage.set(page);
    this.publicCoursesLoading.set(true);
    this.courseState.loadPublicCourses({
      search: this.browseSearchQuery().trim() || undefined,
      pageIndex: page,
      pageSize: this.pageSize()
    });
  }

  openEntryCodeModal(course: CourseListItemResponse): void {
    this.selectedPublicCourse.set(course);
    this.entryCode.set('');
    this.joinError.set('');
    this.showEntryCodeModal.set(true);
  }

  closeEntryCodeModal(): void {
    this.showEntryCodeModal.set(false);
    this.selectedPublicCourse.set(null);
  }

  submitJoinWithCode(): void {
    const code = this.entryCode().trim();
    if (!code) {
      this.joinError.set('Please enter a course entry code.');
      return;
    }
    const course = this.selectedPublicCourse();
    if (course && course.idGenType === 0) {
      this.pendingJoinCode.set(code);
      this.pendingJoinCourseId.set(course.courseId);
      this.showEntryCodeModal.set(false);
      this.openStudentIdModal();
      return;
    }
    this.joinError.set('');
    this.isJoining.set(true);
    this.courseState.joinCourse(
      { generatedCode: code, courseId: course?.courseId },
      (msg) => {
        this.isJoining.set(false);
        this.handleJoinSuccess(msg, course?.courseName ?? '');
      },
      (err) => {
        this.isJoining.set(false);
        const body = err?.error;
        if (body?.message?.toLowerCase().includes('student id') || err?.status === 400 || err?.status === 422) {
          this.pendingJoinCode.set(code);
          this.pendingJoinCourseId.set(course?.courseId ?? '');
          this.showEntryCodeModal.set(false);
          this.openStudentIdModal();
        } else {
          this.joinError.set(body?.message ?? 'Failed to join course.');
        }
      }
    );
  }

  submitJoinByCode(): void {
    const code = this.joinByCodeValue().trim();
    if (!code) {
      this.joinByCodeError.set('Please enter a course entry code.');
      return;
    }
    this.joinByCodeError.set('');
    this.isJoiningByCode.set(true);
    this.courseState.joinCourse(
      { generatedCode: code },
      (msg) => {
        this.isJoiningByCode.set(false);
        this.joinByCodeValue.set('');
        this.handleJoinSuccess(msg);
      },
      (err) => {
        this.isJoiningByCode.set(false);
        const body = err?.error;
        if (body?.message?.toLowerCase().includes('student id') || err?.status === 400 || err?.status === 422) {
          this.pendingJoinCode.set(code);
          this.pendingJoinCourseId.set('');
          this.openStudentIdModal();
        } else {
          this.joinByCodeError.set(body?.message ?? 'Failed to join course.');
        }
      }
    );
  }

  openStudentIdModal(): void {
    this.studentIdValue.set('');
    this.studentIdError.set('');
    this.showStudentIdModal.set(true);
  }

  closeStudentIdModal(): void {
    this.showStudentIdModal.set(false);
  }

  submitWithStudentId(): void {
    const id = this.studentIdValue().trim();
    if (!id) {
      this.studentIdError.set('Please enter your student ID.');
      return;
    }
    this.studentIdError.set('');
    this.isSubmittingStudentId.set(true);
    const body = this.pendingJoinCode()
      ? { generatedCode: this.pendingJoinCode(), studentIdInCourse: id }
      : { courseId: this.pendingJoinCourseId(), studentIdInCourse: id };

    this.courseState.joinCourse(
      body,
      (msg) => {
        this.isSubmittingStudentId.set(false);
        this.handleJoinSuccess(msg);
      },
      (err) => {
        this.isSubmittingStudentId.set(false);
        this.studentIdError.set(err?.error?.message ?? 'Failed to join course.');
      }
    );
  }

  private handleJoinSuccess(message: string, courseName?: string): void {
    const isWaitlisted = message?.toLowerCase().includes('waitlist');
    this.showEntryCodeModal.set(false);
    this.showStudentIdModal.set(false);
    this.showJoinModal.set(false);
    if (isWaitlisted) {
      this.waitlistCourseName.set(courseName ?? '');
      this.showWaitlistModal.set(true);
    } else {
      this.joinSuccess.emit();
    }
  }

  closeWaitlistModal(): void {
    this.showWaitlistModal.set(false);
    this.joinSuccess.emit();
  }
}
