import {
  Component, OnInit, OnDestroy, inject, signal
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { Subject, takeUntil, filter } from 'rxjs';

import { ClassworkStateService } from '../../../../services/classwork-state.service';
import { GradesStateService } from '../../../../services/grades-state.service';
import {
  QuizSubmissionSummary, QuizSubmissionDetail,
  CheatingDetectionReport, SubmissionQuestionDetail
} from '../../../../models/classwork.model';
import { environment } from '@env';

@Component({
  selector: 'app-show-submissions',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './show-submissions.component.html',
  styleUrl: './show-submissions.component.css'
})
export class ShowSubmissionsComponent implements OnInit, OnDestroy {
  private readonly route          = inject(ActivatedRoute);
  private readonly router         = inject(Router);
  private readonly classworkState = inject(ClassworkStateService);
  private readonly gradesState    = inject(GradesStateService);
  private readonly destroy$       = new Subject<void>();

  courseId   = '';
  quizId     = '';
  quizTitle  = signal('');

  readonly submissions$     = this.classworkState.submissions$;
  readonly submissionDetail$ = this.classworkState.submissionDetail$;
  readonly cheatingReport$  = this.classworkState.cheatingReport$;
  readonly loading$         = this.classworkState.loading$;
  readonly error$           = this.classworkState.error$;

  // Modal state
  showDetailModal  = signal(false);
  showReportModal  = signal(false);
  selectedSubmissionId = signal<string | null>(null);
  reportError      = signal('');

  // Question-level grading state
  editingQuestionId = signal<string | null>(null);
  editingQuestionScore = signal<number | null>(null);
  questionGradingLoading = signal(false);

  // Overall submission grading
  editingOverallGrade = signal(false);
  editingOverallScore = signal<number | null>(null);
  overallGradingLoading = signal(false);

  // Publish
  publishLoading = signal(false);

  ngOnInit(): void {
    this.courseId  = this.route.snapshot.paramMap.get('courseId')
                  ?? this.route.snapshot.parent?.paramMap.get('id')
                  ?? '';
    this.quizId    = this.route.snapshot.paramMap.get('quizId')   ?? '';
    const state    = history.state;
    this.quizTitle.set(state?.quizTitle ?? this.route.snapshot.queryParamMap.get('quizTitle') ?? 'Quiz');

    this.classworkState.loadSubmissions(this.courseId, this.quizId);
  }

  ngOnDestroy(): void {
    this.classworkState.clearSubmissions();
    this.classworkState.clearSubmissionDetail();
    this.classworkState.clearCheatingReport();
    this.destroy$.next();
    this.destroy$.complete();
  }

  // ── Navigation ────────────────────────────────────────────────────────

  goBack(): void {
    this.router.navigate(['/courses', this.courseId, 'classwork']);
  }

  // ── Submission list helpers ───────────────────────────────────────────

  gradedCount(submissions: QuizSubmissionSummary[]): number {
    return submissions.filter(s => s.gradingStatus === 'Graded').length;
  }

  pendingCount(submissions: QuizSubmissionSummary[]): number {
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

  // ── View Details modal ────────────────────────────────────────────────

  openDetailModal(submissionId: string): void {
    this.selectedSubmissionId.set(submissionId);
    this.classworkState.loadSubmissionDetail(this.courseId, this.quizId, submissionId);
    this.showDetailModal.set(true);
  }

  closeDetailModal(): void {
    this.showDetailModal.set(false);
    this.selectedSubmissionId.set(null);
    this.classworkState.clearSubmissionDetail();
  }

  // ── Cheating Report modal ─────────────────────────────────────────────

  openReportModal(submissionId: string): void {
    this.selectedSubmissionId.set(submissionId);
    this.reportError.set('');
    this.classworkState.loadCheatingReport(this.courseId, this.quizId, submissionId);
    this.showReportModal.set(true);

    this.error$
      .pipe(
        filter(err => !!err && this.showReportModal()),
        takeUntil(this.destroy$)
      )
      .subscribe(() => {
        this.reportError.set('not_found');
        this.classworkState.clearError();
      });
  }

  closeReportModal(): void {
    this.showReportModal.set(false);
    this.selectedSubmissionId.set(null);
    this.reportError.set('');
    this.classworkState.clearCheatingReport();
  }

  // ── Detail helpers ────────────────────────────────────────────────────

  scorePercent(detail: QuizSubmissionDetail): number {
    if (!detail.quizTotalPoints) return 0;
    return Math.round((detail.totalScore / detail.quizTotalPoints) * 1000) / 10;
  }

  scoreColorClass(pct: number): string {
    if (pct >= 80) return 'score-green';
    if (pct >= 60) return 'score-orange';
    return 'score-red';
  }

  mcqQuestions(questions: SubmissionQuestionDetail[]): SubmissionQuestionDetail[] {
    return questions.filter(q => q.questionType === 'MCQ' || q.questionType === '0' || Number(q.questionType) === 0)
                    .sort((a, b) => a.orderIndex - b.orderIndex);
  }

  writtenQuestions(questions: SubmissionQuestionDetail[]): SubmissionQuestionDetail[] {
    return questions.filter(q => q.questionType === 'Written' || q.questionType === '1' || Number(q.questionType) === 1)
                    .sort((a, b) => a.orderIndex - b.orderIndex);
  }

  isOptionSelected(q: SubmissionQuestionDetail, optionIndex: number): boolean {
    return q.studentAnswer?.chosenOptionIndex === optionIndex;
  }

  isOptionCorrect(q: SubmissionQuestionDetail, optionIndex: number): boolean {
    return q.correctOptionIndex === optionIndex;
  }

  optionClass(q: SubmissionQuestionDetail, optionIndex: number): string {
    const selected = this.isOptionSelected(q, optionIndex);
    const correct  = this.isOptionCorrect(q, optionIndex);
    if (selected && correct)  return 'opt-correct';
    if (selected && !correct) return 'opt-wrong';
    if (!selected && correct) return 'opt-correct-unselected';
    return '';
  }

  // ── Risk score helpers ────────────────────────────────────────────────

  riskColorClass(score: number): string {
    if (score > 70) return 'risk-red';
    if (score > 40) return 'risk-orange';
    return 'risk-green';
  }

  formatReportJson(json: string): string {
    try { return JSON.stringify(JSON.parse(json), null, 2); }
    catch { return json; }
  }

  reportCollapsed = signal(true);
  toggleReport(): void { this.reportCollapsed.update(v => !v); }

  mediaUrl(path: string | null | undefined): string {
    if (!path) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return `${environment.mediaUrl}${path.startsWith('/') ? '' : '/'}${path}`;
  }

  // ── Question-level grading ────────────────────────────────────────────

  editingAnswerId = signal<string | null>(null);

  startEditQuestionScore(questionId: string, currentScore: number, q?: any): void {
    this.editingQuestionId.set(questionId);
    this.editingQuestionScore.set(currentScore);
    const target = q?.studentAnswer?.answerId ?? q?.studentAnswer?.id ?? q?.answerId ?? q?.id ?? questionId;
    this.editingAnswerId.set(target);
  }

  cancelEditQuestionScore(): void {
    this.editingQuestionId.set(null);
    this.editingQuestionScore.set(null);
    this.editingAnswerId.set(null);
  }

  saveQuestionScore(): void {
    const questionId = this.editingQuestionId();
    const score = this.editingQuestionScore();
    const submissionId = this.selectedSubmissionId();
    if (!questionId || score === null || score === undefined || !submissionId) return;

    const answerId = this.editingAnswerId() ?? questionId;

    this.questionGradingLoading.set(true);
    this.gradesState.gradeQuizQuestionAnswer(
      this.courseId, this.quizId, submissionId, answerId, score
    ).subscribe({
      next: (res: any) => {
        this.questionGradingLoading.set(false);
        this.editingQuestionId.set(null);
        this.editingQuestionScore.set(null);

        const updatedScore = res?.data?.score ?? res?.score ?? score;
        this.classworkState.updateLocalQuestionScore(questionId, updatedScore);
      },
      error: () => {
        this.questionGradingLoading.set(false);
      }
    });
  }

  onQuestionScoreKeydown(event: KeyboardEvent): void {
    if (event.key === 'Enter') {
      event.preventDefault();
      this.saveQuestionScore();
    } else if (event.key === 'Escape') {
      this.cancelEditQuestionScore();
    }
  }

  // ── Overall submission grading ───────────────────────────────────────

  startEditOverallGrade(currentScore: number): void {
    this.editingOverallGrade.set(true);
    this.editingOverallScore.set(currentScore);
  }

  cancelEditOverallGrade(): void {
    this.editingOverallGrade.set(false);
    this.editingOverallScore.set(null);
  }

  saveOverallGrade(): void {
    const score = this.editingOverallScore();
    const submissionId = this.selectedSubmissionId();
    if (score === null || score === undefined || !submissionId) return;

    this.overallGradingLoading.set(true);
    this.gradesState.gradeSubmission(
      this.courseId, 'quiz', this.quizId, submissionId, score
    ).subscribe({
      next: (res: any) => {
        this.overallGradingLoading.set(false);
        this.editingOverallGrade.set(false);
        this.editingOverallScore.set(null);

        const updatedScore = res?.data?.totalScore ?? res?.totalScore ?? score;
        this.classworkState.updateLocalOverallScore(updatedScore);

        this.classworkState.loadSubmissions(this.courseId, this.quizId);
      },
      error: () => {
        this.overallGradingLoading.set(false);
      }
    });
  }

  onOverallGradeKeydown(event: KeyboardEvent): void {
    if (event.key === 'Enter') {
      event.preventDefault();
      this.saveOverallGrade();
    } else if (event.key === 'Escape') {
      this.cancelEditOverallGrade();
    }
  }

  // ── Publish ───────────────────────────────────────────────────────

  publishGrades(): void {
    this.publishLoading.set(true);
    this.gradesState.publishGrades(this.courseId, 'quiz', this.quizId).subscribe({
      next: () => this.publishLoading.set(false),
      error: () => this.publishLoading.set(false)
    });
  }
}
