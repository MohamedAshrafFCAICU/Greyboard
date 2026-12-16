import {
  Component, OnInit, OnDestroy, inject, signal, computed, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { Subject, takeUntil, filter } from 'rxjs';

import { ClassworkStateService } from '../../../../services/classwork-state.service';
import { ClassworkApiService } from '../../../../api/classwork-api.service';
import { GradesStateService } from '../../../../services/grades-state.service';
import {
  AssignmentSubmissionListItem,
  InstructorSubmissionDetail,
  PlagiarismReport
} from '../../../../models/classwork.model';
import { NotificationService } from '../../../../../../shared/services/notification.service';

@Component({
  selector: 'app-assignment-show-submissions',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './show-submissions.component.html',
  styleUrl: './show-submissions.component.css'
})
export class AssignmentShowSubmissionsComponent implements OnInit, OnDestroy {
  private readonly route          = inject(ActivatedRoute);
  private readonly router         = inject(Router);
  private readonly classworkState = inject(ClassworkStateService);
  private readonly classworkApi   = inject(ClassworkApiService);
  private readonly gradesState    = inject(GradesStateService);
  private readonly notif          = inject(NotificationService);
  private readonly cdr            = inject(ChangeDetectorRef);
  private readonly destroy$       = new Subject<void>();

  courseId       = '';
  assignmentId   = '';
  assignmentTitle = signal('');
  assignmentMaxPoints = signal<number | null>(null);
  assignmentDueDate = signal<string | null>(null);
  checkPlagiarism = signal<boolean>(false);

  isBeforeDeadline = computed(() => {
    const due = this.assignmentDueDate();
    if (!due) return false;
    const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(due) ? due : due + 'Z';
    return new Date() < new Date(norm);
  });

  // Grading state
  editingGradeSubmissionId = signal<string | null>(null);
  editingGradeScore = signal<number | null>(null);
  gradingLoading = signal(false);
  gradeSuccess = signal<string | null>(null);
  gradeError = signal<string | null>(null);
  publishLoading = signal(false);
  isPublished = signal(false);

  readonly submissions$     = this.classworkState.assignmentSubmissions$;
  readonly submissionDetail$ = this.classworkState.assignmentSubmissionDetail$;
  readonly plagiarismReport$ = this.classworkState.plagiarismReport$;
  readonly loading$         = this.classworkState.assignmentLoading$;
  readonly error$           = this.classworkState.assignmentError$;

  // Modal state
  showDetailModal  = signal(false);
  showReportModal  = signal(false);
  selectedSubmissionId = signal<string | null>(null);
  reportError      = signal('');
  reportCollapsed  = signal(true);
  rawJsonCollapsed = signal(true);

  // Plagiarism status update
  updatingStatus = signal(false);

  ngOnInit(): void {
    this.courseId      = this.route.snapshot.paramMap.get('courseId')
                      ?? this.route.snapshot.parent?.paramMap.get('id')
                      ?? '';
    this.assignmentId  = this.route.snapshot.paramMap.get('assignmentId') ?? '';
    const state        = history.state;
    this.assignmentTitle.set(state?.assignmentTitle ?? this.route.snapshot.queryParamMap.get('assignmentTitle') ?? 'Assignment');
    this.assignmentMaxPoints.set(state?.assignmentMaxPoints ?? null);
    this.assignmentDueDate.set(state?.assignmentDueDate ?? null);
    
    if (state && 'isPublished' in state) {
      this.isPublished.set(!!state.isPublished);
    }
    if (state && 'checkPlagiarism' in state && 'isPublished' in state) {
      this.checkPlagiarism.set(state.checkPlagiarism);
    } else {
      if (state && 'checkPlagiarism' in state) {
        this.checkPlagiarism.set(state.checkPlagiarism);
      }
      this.classworkApi.getAssignmentById(this.courseId, this.assignmentId).subscribe({
        next: (res) => {
          if (res.data) {
            this.checkPlagiarism.set(res.data.checkPlagiarism ?? false);
            this.isPublished.set(!!res.data.isPublished);
            this.assignmentDueDate.set(res.data.dueDate);
            if (!this.assignmentMaxPoints()) {
              this.assignmentMaxPoints.set(res.data.maxPoints);
            }
            this.cdr.markForCheck();
          }
        }
      });
    }

    this.classworkState.loadAssignmentSubmissions(this.courseId, this.assignmentId);
  }

  ngOnDestroy(): void {
    this.classworkState.clearAssignmentSubmissions();
    this.classworkState.clearAssignmentSubmissionDetail();
    this.classworkState.clearPlagiarismReport();
    this.destroy$.next();
    this.destroy$.complete();
  }


  goBack(): void {
    this.router.navigate(['/courses', this.courseId, 'classwork']);
  }


  gradedCount(submissions: AssignmentSubmissionListItem[]): number {
    return submissions.filter(s => s.gradingStatus === 'Graded').length;
  }

  pendingCount(submissions: AssignmentSubmissionListItem[]): number {
    return submissions.filter(s => s.gradingStatus === 'Pending').length;
  }

  getInitials(name: string): string {
    return name.split(' ').slice(0, 2).map(n => n[0]?.toUpperCase() ?? '').join('');
  }

  avatarColor(name: string): string {
    const colors = ['#374151','#1d4ed8','#6d28d9','#0f766e','#b45309','#be185d','#15803d','#c2410c'];
    let hash = 0;
    for (let i = 0; i < name.length; i++) hash = name.charCodeAt(i) + ((hash << 5) - hash);
    return colors[Math.abs(hash) % colors.length];
  }

  formatDateTime(iso: string): string {
    if (!iso) return '—';
    try {
      const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(iso) ? iso : iso + 'Z';
      return new Date(normalized).toLocaleString(undefined, {
        year: 'numeric', month: 'short', day: 'numeric',
        hour: '2-digit', minute: '2-digit', hour12: true
      });
    } catch { return iso; }
  }


  startGrading(submissionId: string, currentGrade: number | null): void {
    this.editingGradeSubmissionId.set(submissionId);
    this.editingGradeScore.set(currentGrade ?? 0);
    this.gradeError.set(null);
  }

  cancelGrading(): void {
    this.editingGradeSubmissionId.set(null);
    this.editingGradeScore.set(null);
  }

  saveGrade(): void {
    const submissionId = this.editingGradeSubmissionId();
    const score = this.editingGradeScore();
    if (!submissionId || score === null || score === undefined) return;

    // Validate score boundaries (0 - assignmentMaxPoints or 2147483647 max)
    const maxPoints = this.assignmentMaxPoints() ?? 2147483647;
    if (score < -2147483647) {
      this.notif.error('Score is too small.');
      return;
    }
    if (score > maxPoints) {
      this.notif.error(`Score cannot exceed the maximum points allowed (${maxPoints}).`);
      return;
    }
    if (score > 2147483647) {
      this.notif.error('Score is too large.');
      return;
    }

    this.gradingLoading.set(true);
    this.gradesState.gradeSubmission(
      this.courseId, 'assignment', this.assignmentId, submissionId, score
    ).subscribe({
      next: () => {
        this.gradingLoading.set(false);
        this.editingGradeSubmissionId.set(null);
        this.editingGradeScore.set(null);
        this.classworkState.loadAssignmentSubmissions(this.courseId, this.assignmentId);
      },
      error: () => {
        this.gradingLoading.set(false);
      }
    });
  }

  publishGrades(): void {
    this.publishLoading.set(true);
    this.gradesState.publishGrades(this.courseId, 'assignment', this.assignmentId).subscribe({
      next: () => {
        this.publishLoading.set(false);
        this.isPublished.set(true);
        this.notif.success('Grades published successfully.');
        this.cdr.markForCheck();
      },
      error: (err) => {
        this.publishLoading.set(false);
        const code = err?.error?.errorCode ?? err?.error?.code ?? '';
        const errMsg = err?.error?.message ?? err?.message ?? 'Failed to publish grades.';
        if (code === 'AlreadyPublished' || errMsg.toLowerCase().includes('already been published')) {
          this.isPublished.set(true);
        }
        this.notif.error(errMsg);
        this.cdr.markForCheck();
      }
    });
  }

  onGradeKeydown(event: KeyboardEvent): void {
    if (event.key === 'Enter') {
      event.preventDefault();
      this.saveGrade();
    } else if (event.key === 'Escape') {
      this.cancelGrading();
    }
  }

  formatFileSize(bytes: number): string {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }


  openDetailModal(submissionId: string): void {
    this.selectedSubmissionId.set(submissionId);
    this.classworkState.loadAssignmentSubmissionDetail(this.courseId, this.assignmentId, submissionId);
    this.showDetailModal.set(true);
  }

  closeDetailModal(): void {
    this.showDetailModal.set(false);
    this.selectedSubmissionId.set(null);
    this.classworkState.clearAssignmentSubmissionDetail();
  }

  downloadAttachment(submissionId: string, attachmentId: string, fileName: string): void {
    this.classworkState.downloadSubmissionAttachment(
      this.courseId,
      this.assignmentId,
      submissionId,
      attachmentId,
      fileName
    );
  }

  viewAttachment(submissionId: string, attachmentId: string, fileName: string): void {
    this.classworkState.viewSubmissionAttachment(
      this.courseId,
      this.assignmentId,
      submissionId,
      attachmentId,
      fileName
    );
  }


  openReportModal(submissionId: string): void {
    this.selectedSubmissionId.set(submissionId);
    this.reportError.set('');
    this.reportCollapsed.set(true);
    this.classworkState.loadPlagiarismReport(this.courseId, this.assignmentId, submissionId);
    this.showReportModal.set(true);

    this.error$
      .pipe(
        filter(err => !!err && this.showReportModal()),
        takeUntil(this.destroy$)
      )
      .subscribe(() => {
        this.reportError.set('not_found');
        this.classworkState.clearAssignmentError();
      });
  }

  closeReportModal(): void {
    this.showReportModal.set(false);
    this.selectedSubmissionId.set(null);
    this.reportError.set('');
    this.reportCollapsed.set(true);
    this.rawJsonCollapsed.set(true);
    this.classworkState.clearPlagiarismReport();
  }

  toggleReport(): void {
    this.reportCollapsed.update(v => !v);
  }

  toggleRawJson(): void {
    this.rawJsonCollapsed.update(v => !v);
  }

  formatReportJson(json: string): string {
    try { return JSON.stringify(JSON.parse(json), null, 2); }
    catch { return json; }
  }

  parseReportJson(json: string): any {
    try {
      return JSON.parse(json);
    } catch {
      return null;
    }
  }

  isArchiveReport(parsed: any): boolean {
    return parsed?.submissionType === 'archive' && Array.isArray(parsed?.fileResults);
  }

  getSubmissionTypeLabel(type: string): string {
    const labels: Record<string, string> = {
      'archive': 'Multiple Files (Archive)',
      'single': 'Single File'
    };
    return labels[type] || type;
  }

  getRiskLevelLabel(level: string): string {
    const labels: Record<string, string> = {
      'critical': 'Critical',
      'high': 'High',
      'medium': 'Medium',
      'low': 'Low'
    };
    return labels[level?.toLowerCase()] || level;
  }

  getRiskLevelClass(level: string): string {
    const classes: Record<string, string> = {
      'critical': 'risk-critical',
      'high': 'risk-red',
      'medium': 'risk-orange',
      'low': 'risk-green'
    };
    return classes[level?.toLowerCase()] || 'risk-orange';
  }

  getVerdictLabel(verdict: string): string {
    const labels: Record<string, string> = {
      'SUSPICIOUS': 'Suspicious',
      'FLAGGED': 'Flagged',
      'CLEAR': 'Clear'
    };
    return labels[verdict] || verdict;
  }

  getDetectorLabel(detector: string): string {
    const labels: Record<string, string> = {
      'syntax': 'Code Syntax',
      'fingerprint': 'Code Pattern',
      'semantic': 'Code Meaning',
      'structural': 'Code Structure'
    };
    return labels[detector] || detector;
  }

  formatPercentage(score: number): string {
    return `${Math.round(score * 100)}%`;
  }

  riskColorClass(score: number): string {
    if (score > 70) return 'risk-red';
    if (score > 40) return 'risk-orange';
    return 'risk-green';
  }

  toggleCheatedStatus(report: PlagiarismReport): void {
    if (!this.selectedSubmissionId()) return;
    this.updatingStatus.set(true);
    this.classworkState.updatePlagiarismStatus(
      this.courseId,
      this.assignmentId,
      this.selectedSubmissionId()!,
      !report.isCheated
    );

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.updatingStatus.set(false);
        sub.unsubscribe();
      }
    });
  }
}
