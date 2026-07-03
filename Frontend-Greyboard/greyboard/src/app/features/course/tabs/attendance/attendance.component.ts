import {
  Component, inject, OnInit, OnDestroy, signal, ViewChild, HostListener,
  ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';


import { AttendanceStateService } from '../../services/attendance-state.service';
import { CourseStateService } from '../../services/course-state.service';
import { AttendanceTopic, QRCodeGenerationResponse, GenerateQRCodeRequest } from '../../models/attendance.model';
import { UserRole } from '../../models/course.model';
import { GenerateQRDialogComponent } from './generate-qr-dialog/generate-qr-dialog.component';
import { QRCodeDisplayComponent } from './qr-code-display/qr-code-display.component';
import { QRCodeScannerComponent } from './qr-code-scanner/qr-code-scanner.component';
import { AddStudentDialogComponent } from './add-student-dialog/add-student-dialog.component';
import { AttendanceTopicItemComponent } from './attendance-topic-item/attendance-topic-item.component';
import { StudentTopicCardComponent } from './student-topic-card/student-topic-card.component';
import { NotificationService } from '../../../../shared/services/notification.service';

@Component({
  selector: 'app-attendance',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, GenerateQRDialogComponent, QRCodeDisplayComponent, QRCodeScannerComponent, AddStudentDialogComponent, AttendanceTopicItemComponent, StudentTopicCardComponent],
  templateUrl: './attendance.component.html',
  styleUrl: './attendance.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class AttendanceComponent implements OnInit, OnDestroy {
  private readonly route           = inject(ActivatedRoute);
  private readonly attendanceState = inject(AttendanceStateService);
  private readonly courseState     = inject(CourseStateService);
  private readonly notif           = inject(NotificationService);
  private readonly cdr             = inject(ChangeDetectorRef);
  private readonly destroy$        = new Subject<void>();

  @ViewChild(AddStudentDialogComponent) addStudentDialog?: AddStudentDialogComponent;

  // State observables
  readonly attendanceTopics$ = this.attendanceState.attendanceTopics$;
  readonly loading$          = this.attendanceState.loading$;
  readonly error$            = this.attendanceState.error$;
  readonly displayError     = signal<string | null>(null);
  readonly currentQRCode$    = this.attendanceState.currentQRCode$;
  readonly userRole$         = this.courseState.userRole$;

  courseId = '';
  userRole = signal<UserRole | null>(null);

  // Tracks which topic IDs are expanded
  expandedTopicIds = signal<Set<string>>(new Set());

  // ── Generate QR Dialog ────────────────────────────────────────
  showGenerateQRDialog  = signal(false);
  qrFormSubmitting      = signal(false);
  qrFormError           = signal('');
  generateQRInitialTopic = signal<string | null>(null);
  existingTopicNames    = signal<string[]>([]);

  // ── QR Code Display ───────────────────────────────────────────
  showQRDisplay   = signal(false);
  currentQRCode   = signal<QRCodeGenerationResponse | null>(null);

  // ── Scan QR Dialog (student) ──────────────────────────────────
  showScannerDialog = signal(false);

  // ── Add Student Dialog ────────────────────────────────────────
  showAddStudentDialog    = signal(false);
  addStudentTopicId       = signal<string | null>(null);
  addStudentSubmitting    = signal(false);
  addStudentError         = signal('');

  // ── Delete Topic Confirm ──────────────────────────────────────
  showDeleteTopicDialog    = signal(false);
  deletingTopicId          = signal<string | null>(null);
  deletingTopicName        = signal('');
  deleteTopicSubmitting    = signal(false);
  deleteTopicError         = signal('');

  // ── Remove Scan Confirm ───────────────────────────────────────
  showRemoveScanDialog    = signal(false);
  removingScanTopicId     = signal<string | null>(null);
  removingScanId          = signal<string | null>(null);
  removeScanSubmitting    = signal(false);
  removeScanError         = signal('');

  // ── Publish Grades Confirm ────────────────────────────────────
  showPublishGradesDialog  = signal(false);
  publishingTopicId        = signal<string | null>(null);
  publishingTopicName      = signal('');
  publishGradesSubmitting  = signal(false);
  publishGradesError       = signal('');
  publishGradesSuccess     = signal('');

  // ── Success snackbar ──────────────────────────────────────────
  successMessage = signal('');
  private successTimeout: ReturnType<typeof setTimeout> | null = null;

  get isInstructor(): boolean {
    const r = this.userRole();
    return r === 'Creator' || r === 'Instructor';
  }

  get isStudent(): boolean {
    return this.userRole() === 'Student';
  }

  /** Close any open confirmation dialog when Escape is pressed. */
  @HostListener('document:keydown.escape')
  onEscapeKey(): void {
    if (this.showDeleteTopicDialog())  { this.closeDeleteTopicDialog();  return; }
    if (this.showRemoveScanDialog())   { this.closeRemoveScanDialog();   return; }
    if (this.showPublishGradesDialog()) { this.closePublishGradesDialog(); return; }
  }

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => {
        this.userRole.set(role);
        this.cdr.markForCheck();
      });

    this.attendanceState.error$
      .pipe(takeUntil(this.destroy$))
      .subscribe(err => {
        this.displayError.set(this.filterAttendanceError(err));
        this.cdr.markForCheck();
      });

    this.attendanceState.loadAttendanceTopics(this.courseId);

    // Keep a snapshot of existing topic names for the Generate QR form
    this.attendanceTopics$
      .pipe(takeUntil(this.destroy$))
      .subscribe(topics => {
        if (topics) {
          this.existingTopicNames.set(topics.map(t => t.topicName));
        }
      });

    // React to QR code generation success
    this.currentQRCode$
      .pipe(takeUntil(this.destroy$))
      .subscribe(qr => {
        if (qr) {
          this.currentQRCode.set(qr);
          this.showGenerateQRDialog.set(false);
          this.showQRDisplay.set(true);
        }
      });
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
    if (this.successTimeout) clearTimeout(this.successTimeout);
  }

  private filterAttendanceError(error: string | null): string | null {
    const deniedModules = 'Only instructors can manage modules in this course.';
    if (this.isStudent && error?.trim() === deniedModules) {
      return null;
    }
    return error;
  }

  // ── Topic expand/collapse ─────────────────────────────────────

  toggleTopicExpansion(topicId: string): void {
    const current = new Set(this.expandedTopicIds());
    if (current.has(topicId)) {
      current.delete(topicId);
    } else {
      current.add(topicId);
    }
    this.expandedTopicIds.set(current);
  }

  isTopicExpanded(topicId: string): boolean {
    return this.expandedTopicIds().has(topicId);
  }

  // ── Generate QR Dialog ────────────────────────────────────────

  openGenerateQRDialog(): void {
    this.qrFormError.set('');
    this.qrFormSubmitting.set(false);
    this.attendanceState.clearCurrentQRCode();
    this.showGenerateQRDialog.set(true);
  }

  closeGenerateQRDialog(): void {
    this.showGenerateQRDialog.set(false);
  }

  /**
   * Called when the GenerateQRDialogComponent emits its submitRequest event.
   * Forwards the validated request to the state service and handles
   * loading/error state.
   */
  onGenerateQRSubmit(request: GenerateQRCodeRequest): void {
    this.qrFormSubmitting.set(true);
    this.qrFormError.set('');

    this.attendanceState.generateQRCode(this.courseId, request);

    // Watch loading to detect completion
    const sub = this.loading$.pipe(takeUntil(this.destroy$)).subscribe(loading => {
      if (!loading) {
        this.qrFormSubmitting.set(false);
        this.error$.pipe(takeUntil(this.destroy$)).subscribe(err => {
          if (err) this.qrFormError.set(err);
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── QR Code Display ───────────────────────────────────────────

  closeQRDisplay(): void {
    this.showQRDisplay.set(false);
    this.attendanceState.clearCurrentQRCode();
  }

  regenerateQR(): void {
    const qr = this.currentQRCode();
    this.closeQRDisplay();
    // Pre-fill the topic name from the last QR code
    this.generateQRInitialTopic.set(qr?.topicName ?? null);
    this.openGenerateQRDialog();
  }

  // ── Scanner Dialog (student) ──────────────────────────────────

  openScannerDialog(): void {
    this.showScannerDialog.set(true);
  }

  closeScannerDialog(): void {
    this.showScannerDialog.set(false);
  }

  // ── Add Student Dialog ────────────────────────────────────────

  openAddStudentDialog(topicId: string): void {
    this.addStudentTopicId.set(topicId);
    this.addStudentError.set('');
    this.addStudentSubmitting.set(false);
    this.showAddStudentDialog.set(true);
  }

  closeAddStudentDialog(): void {
    this.showAddStudentDialog.set(false);
    this.addStudentTopicId.set(null);
  }

  submitAddStudent(studentId: string): void {
    const topicId = this.addStudentTopicId();
    if (!topicId) return;

    this.addStudentSubmitting.set(true);
    this.addStudentDialog?.setSubmitting(true);
    this.addStudentDialog?.setError('');

    this.attendanceState.addStudent(
      this.courseId,
      topicId,
      studentId
    );

    const sub = this.loading$.pipe(takeUntil(this.destroy$)).subscribe(loading => {
      if (!loading) {
        this.addStudentSubmitting.set(false);
        this.addStudentDialog?.setSubmitting(false);
        this.error$.pipe(takeUntil(this.destroy$)).subscribe(err => {
          if (err) {
            this.addStudentError.set(err);
            this.addStudentDialog?.setError(err);
          } else {
            this.closeAddStudentDialog();
            this.showSuccess('Student added successfully.');
          }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Delete Topic Confirm ──────────────────────────────────────

  confirmDeleteTopic(topic: AttendanceTopic): void {
    this.deletingTopicId.set(topic.id);
    this.deletingTopicName.set(topic.topicName);
    this.deleteTopicError.set('');
    this.deleteTopicSubmitting.set(false);
    this.showDeleteTopicDialog.set(true);
  }

  closeDeleteTopicDialog(): void {
    this.showDeleteTopicDialog.set(false);
    this.deletingTopicId.set(null);
  }

  doDeleteTopic(): void {
    const topicId = this.deletingTopicId();
    if (!topicId) return;

    this.deleteTopicSubmitting.set(true);
    this.deleteTopicError.set('');

    this.attendanceState.deleteTopic(this.courseId, topicId);

    const sub = this.loading$.pipe(takeUntil(this.destroy$)).subscribe(loading => {
      if (!loading) {
        this.deleteTopicSubmitting.set(false);
        this.error$.pipe(takeUntil(this.destroy$)).subscribe(err => {
          if (err) {
            this.deleteTopicError.set(err);
          } else {
            this.closeDeleteTopicDialog();
            this.showSuccess('Attendance topic deleted.');
          }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Remove Scan Confirm ───────────────────────────────────────

  confirmRemoveScan(topicId: string, scanId: string): void {
    this.removingScanTopicId.set(topicId);
    this.removingScanId.set(scanId);
    this.removeScanError.set('');
    this.removeScanSubmitting.set(false);
    this.showRemoveScanDialog.set(true);
  }

  closeRemoveScanDialog(): void {
    this.showRemoveScanDialog.set(false);
    this.removingScanTopicId.set(null);
    this.removingScanId.set(null);
  }

  doRemoveScan(): void {
    const topicId = this.removingScanTopicId();
    const scanId  = this.removingScanId();
    if (!topicId || !scanId) return;

    this.removeScanSubmitting.set(true);
    this.removeScanError.set('');

    this.attendanceState.removeScan(this.courseId, topicId, scanId);

    const sub = this.loading$.pipe(takeUntil(this.destroy$)).subscribe(loading => {
      if (!loading) {
        this.removeScanSubmitting.set(false);
        this.error$.pipe(takeUntil(this.destroy$)).subscribe(err => {
          if (err) {
            this.removeScanError.set(err);
          } else {
            this.closeRemoveScanDialog();
            this.showSuccess('Attendance record removed.');
          }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Publish Grades Confirm ────────────────────────────────────

  confirmPublishGrades(topic: AttendanceTopic): void {
    this.publishingTopicId.set(topic.id);
    this.publishingTopicName.set(topic.topicName);
    this.publishGradesError.set('');
    this.publishGradesSuccess.set('');
    this.publishGradesSubmitting.set(false);
    this.showPublishGradesDialog.set(true);
  }

  closePublishGradesDialog(): void {
    this.showPublishGradesDialog.set(false);
    this.publishingTopicId.set(null);
  }

  doPublishGrades(): void {
    const topicId = this.publishingTopicId();
    if (!topicId) return;

    this.publishGradesSubmitting.set(true);
    this.publishGradesError.set('');
    this.publishGradesSuccess.set('');

    this.attendanceState.publishGrades(this.courseId, topicId)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: () => {
          this.publishGradesSubmitting.set(false);
          this.publishGradesSuccess.set(`Grades published for "${this.publishingTopicName()}".`);
          this.notif.success(`Grades published successfully for "${this.publishingTopicName()}".`);
          setTimeout(() => {
            this.closePublishGradesDialog();
            this.showSuccess('Grades published successfully.');
            this.cdr.markForCheck();
          }, 1200);
          this.cdr.markForCheck();
        },
        error: (err) => {
          this.publishGradesSubmitting.set(false);
          const msg = err?.error?.message ?? err?.message ?? 'Failed to publish grades.';
          this.publishGradesError.set(msg);
          this.notif.error(msg);
          this.cdr.markForCheck();
        }
      });
  }

  // ── Helpers ───────────────────────────────────────────────────

  getInitials(fullName: string): string {
    if (!fullName) return '?';
    return fullName
      .split(' ')
      .slice(0, 2)
      .map(n => n[0]?.toUpperCase() ?? '')
      .join('');
  }

  /** Returns true if the current user (student) has attended the given topic. */
  hasStudentAttended(topic: AttendanceTopic): boolean {
    // The student's own userId is not directly available here, but scans
    // contain studentUserId. We rely on the backend returning only the
    // current student's scan when in student role — a non-empty scans array
    // means the student has attended.
    return topic.scans.length > 0;
  }

  private showSuccess(msg: string): void {
    this.successMessage.set(msg);
    if (this.successTimeout) clearTimeout(this.successTimeout);
    this.successTimeout = setTimeout(() => this.successMessage.set(''), 3000);
  }
}
