import {
  Component, OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { Subject, takeUntil, filter, take } from 'rxjs';

import { ClassworkStateService } from '../../../../services/classwork-state.service';
import { ClassworkApiService } from '../../../../api/classwork-api.service';
import { GradesStateService } from '../../../../services/grades-state.service';
import {
  QuizSubmissionSummary, QuizSubmissionDetail,
  CheatingDetectionReport, SubmissionQuestionDetail
} from '../../../../models/classwork.model';
import { NotificationService } from '../../../../../../shared/services/notification.service';
import { environment } from '@env';

@Component({
  selector: 'app-show-submissions',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './show-submissions.component.html',
  styleUrl: './show-submissions.component.css'
})
export class ShowSubmissionsComponent implements OnInit, OnDestroy {
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly classworkState = inject(ClassworkStateService);
  private readonly classworkApi = inject(ClassworkApiService);
  private readonly gradesState = inject(GradesStateService);
  private readonly notif = inject(NotificationService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  quizId = '';
  quizTitle = signal('');
  enableCheatDetection = signal<boolean>(false);
  quizTotalPoints = signal<number | null>(null);
  questions = signal<SubmissionQuestionDetail[]>([]);

  readonly submissions$ = this.classworkState.submissions$;
  readonly submissionDetail$ = this.classworkState.submissionDetail$;
  readonly cheatingReport$ = this.classworkState.cheatingReport$;
  readonly loading$ = this.classworkState.loading$;
  readonly error$ = this.classworkState.error$;

  // Modal state
  showDetailModal = signal(false);
  showReportModal = signal(false);
  selectedSubmissionId = signal<string | null>(null);
  reportError = signal('');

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

  // Violation captures
  capturesLoading = signal(false);
  allViolationCaptures = signal<string[]>([]);
  filteredViolationCaptures = signal<string[]>([]);
  violationCapturesMap = signal<Record<string, { url: string; loading: boolean; error: boolean } | undefined>>({});
  currentReport = signal<any | null>(null);
  cheatingScreenshots = signal<{ fileName: string; label: string; time?: string }[]>([]);

  ngOnInit(): void {
    this.courseId = this.route.snapshot.paramMap.get('courseId')
      ?? this.route.snapshot.parent?.paramMap.get('id')
      ?? '';
    this.quizId = this.route.snapshot.paramMap.get('quizId') ?? '';
    const state = history.state;
    this.quizTitle.set(state?.quizTitle ?? this.route.snapshot.queryParamMap.get('quizTitle') ?? 'Quiz');

    if (state && 'enableCheatDetection' in state) {
      this.enableCheatDetection.set(state.enableCheatDetection);
    } else {
      this.classworkApi.getQuizById(this.courseId, this.quizId).subscribe({
        next: (res) => {
          if (res.data) {
            this.enableCheatDetection.set(res.data.enableCheatDetection ?? false);
            this.cdr.markForCheck();
          }
        }
      });
    }

    this.classworkState.loadSubmissions(this.courseId, this.quizId);

    this.submissionDetail$
      .pipe(takeUntil(this.destroy$))
      .subscribe(detail => {
        if (detail?.data) {
          this.quizTotalPoints.set(detail.data.quizTotalPoints);
          this.questions.set(detail.data.questions);
        }
      });
  }

  ngOnDestroy(): void {
    this.classworkState.clearSubmissions();
    this.classworkState.clearSubmissionDetail();
    this.classworkState.clearCheatingReport();
    this.cleanupViolationCaptures();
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
    const colors = ['#374151', '#1d4ed8', '#6d28d9', '#0f766e', '#b45309', '#be185d', '#15803d', '#c2410c'];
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
    this.currentReport.set(null);
    this.cheatingScreenshots.set([]);

    // Load violation captures list
    this.capturesLoading.set(true);
    this.allViolationCaptures.set([]);
    this.filteredViolationCaptures.set([]);
    this.cleanupViolationCaptures();

    // Subscribe to cheating report changes immediately and independently
    this.cheatingReport$
      .pipe(
        filter(r => !!r?.data),
        take(1),
        takeUntil(this.destroy$)
      )
      .subscribe(reportRes => {
        const report = reportRes!.data!;
        this.currentReport.set(report);

        this.updateScreenshotsList(report, this.allViolationCaptures());
        this.cdr.markForCheck();
      });

    // Load cheating report
    this.classworkState.loadCheatingReport(this.courseId, this.quizId, submissionId);

    // Fetch violation captures list
    this.classworkApi.getViolationCaptures(this.courseId, this.quizId, submissionId).subscribe({
      next: (res) => {
        this.capturesLoading.set(false);
        const captures = res?.data ?? [];
        // Backend returns ViolationCaptureResponse objects; extract fileNames
        const files = captures.map((c: any) => typeof c === 'string' ? c : c.fileName);
        this.allViolationCaptures.set(files);

        // Filter captures list if report has loaded
        this.updateScreenshotsList(this.currentReport(), files);
        this.cdr.markForCheck();
      },
      error: () => {
        this.capturesLoading.set(false);
        this.cdr.markForCheck();
      }
    });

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
    this.cleanupViolationCaptures();
    this.cheatingScreenshots.set([]);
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
    const correct = this.isOptionCorrect(q, optionIndex);
    if (selected && correct) return 'opt-correct';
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

  /** Parse suspicious behavior JSON or string into clean structured items */
  getSuspiciousBehaviors(raw: string): { label: string; count?: number; details?: string }[] {
    if (!raw || !raw.trim()) return [];
    try {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) {
        return parsed.map(item => {
          if (typeof item === 'string') return { label: this.formatLabel(item) };
          if (typeof item === 'object' && item !== null) {
            const rawType = item.type ?? item.behavior ?? item.name ?? item.event ?? item.label;
            const label = rawType ? this.formatLabel(String(rawType)) : 'Suspicious Event';
            const count = item.count !== undefined && item.count !== null ? Number(item.count) : undefined;
            const details = item.description ?? item.details ?? item.message;
            return { label, count: !isNaN(count as number) ? count : undefined, details };
          }
          return { label: String(item) };
        });
      } else if (typeof parsed === 'object' && parsed !== null) {
        const rawType = parsed.type ?? parsed.behavior ?? parsed.name ?? parsed.event ?? parsed.label;
        const label = rawType ? this.formatLabel(String(rawType)) : 'Suspicious Event';
        const count = parsed.count !== undefined && parsed.count !== null ? Number(parsed.count) : undefined;
        return [{ label, count: !isNaN(count as number) ? count : undefined }];
      }
    } catch { }

    return raw.split(/[,\n]+/)
      .map(s => s.trim())
      .filter(s => s.length > 0)
      .map(label => ({ label: this.formatLabel(label) }));
  }

  /** Parse detected objects JSON or string into structured items with images and timestamps */
  getDetectedObjects(raw: string): { label: string; count?: number; formattedTime?: string; imagePath?: string }[] {
    if (!raw || !raw.trim()) return [];
    try {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) {
        return parsed.map(item => {
          if (typeof item === 'string') return { label: this.formatLabel(item) };
          if (typeof item === 'object' && item !== null) {
            const timeVal = item.video_time ?? item.timestamp ?? item.time;
            let formattedTime: string | undefined;
            if (timeVal !== undefined && timeVal !== null && !isNaN(Number(timeVal))) {
              const secs = Math.floor(Number(timeVal));
              const m = Math.floor(secs / 60);
              const s = secs % 60;
              formattedTime = `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
            }

            const imagePath = item.image_path ?? item.image ?? item.screenshot ?? item.url;
            let rawLabel = item.object_name ?? item.label ?? item.type ?? item.name;
            if (!rawLabel) {
              if (imagePath && typeof imagePath === 'string') {
                if (imagePath.toUpperCase().includes('OBJECT_DETECTED')) rawLabel = 'Prohibited Object';
                else if (imagePath.toUpperCase().includes('PHONE')) rawLabel = 'Mobile Phone';
                else rawLabel = 'Violation Capture';
              } else {
                rawLabel = 'Detected Object';
              }
            }

            const count = item.count !== undefined && item.count !== null ? Number(item.count) : undefined;
            return {
              label: this.formatLabel(String(rawLabel)),
              count: !isNaN(count as number) ? count : undefined,
              formattedTime,
              imagePath
            };
          }
          return { label: String(item) };
        });
      } else if (typeof parsed === 'object' && parsed !== null) {
        return this.getDetectedObjects(JSON.stringify([parsed]));
      }
    } catch { }

    return raw.split(/[,\n]+/)
      .map(s => s.trim())
      .filter(s => s.length > 0)
      .map(label => ({ label: this.formatLabel(label) }));
  }

  formatLabel(raw: string): string {
    if (!raw) return 'Unknown Event';
    const upper = raw.trim().toUpperCase();
    if (upper === 'OBJECT_DETECTED') return 'Prohibited Object Detected';
    if (upper === 'MOUTH_MOVING') return 'Mouth Moving / Speaking';
    if (upper === 'NO_FACE' || upper === 'FACE_MISSING') return 'Student Face Missing';
    if (upper === 'MULTIPLE_FACES') return 'Multiple Faces Detected';
    if (upper === 'LOOKING_AWAY') return 'Looking Away from Screen';
    if (upper === 'TAB_SWITCH') return 'Browser Tab Switched / Focus Lost';
    if (upper === 'PHONE_DETECTED' || upper === 'CELL_PHONE') return 'Mobile Phone Detected';

    return raw.replace(/_/g, ' ')
      .replace(/\w\S*/g, w => w.charAt(0).toUpperCase() + w.substr(1).toLowerCase());
  }

  riskLabel(score: number): string {
    if (score > 70) return 'High Risk';
    if (score > 40) return 'Medium Risk';
    return 'Low Risk';
  }

  behaviorIcon(behavior: string): string {
    const b = behavior.toLowerCase();
    if (b.includes('tab') || b.includes('switch') || b.includes('window')) return 'fa-solid fa-arrow-right-arrow-left';
    if (b.includes('face') || b.includes('look') || b.includes('gaze') || b.includes('away')) return 'fa-solid fa-eye-slash';
    if (b.includes('phone') || b.includes('mobile') || b.includes('device')) return 'fa-solid fa-mobile-screen';
    if (b.includes('person') || b.includes('people') || b.includes('multiple')) return 'fa-solid fa-user-group';
    if (b.includes('voice') || b.includes('speak') || b.includes('audio') || b.includes('talk') || b.includes('mouth')) return 'fa-solid fa-comment-dots';
    if (b.includes('copy') || b.includes('paste')) return 'fa-solid fa-copy';
    if (b.includes('book') || b.includes('note') || b.includes('paper')) return 'fa-solid fa-book-open';
    if (b.includes('object') || b.includes('prohibited')) return 'fa-solid fa-box-open';
    return 'fa-solid fa-triangle-exclamation';
  }

  objectIcon(obj: string): string {
    const o = obj.toLowerCase();
    if (o.includes('phone') || o.includes('mobile') || o.includes('cell')) return 'fa-solid fa-mobile-screen';
    if (o.includes('book') || o.includes('note') || o.includes('paper')) return 'fa-solid fa-book';
    if (o.includes('earphone') || o.includes('earpiece') || o.includes('headphone') || o.includes('earbud')) return 'fa-solid fa-headphones';
    if (o.includes('person') || o.includes('face') || o.includes('human')) return 'fa-solid fa-user';
    if (o.includes('screen') || o.includes('monitor') || o.includes('laptop') || o.includes('computer')) return 'fa-solid fa-laptop';
    if (o.includes('watch') || o.includes('smart')) return 'fa-regular fa-clock';
    if (o.includes('violation') || o.includes('capture')) return 'fa-solid fa-camera';
    return 'fa-solid fa-box-open';
  }

  onImageError(event: Event): void {
    const img = event.target as HTMLImageElement;
    if (img) {
      img.style.display = 'none';
      if (img.parentElement) {
        img.parentElement.classList.add('img-fallback');
      }
    }
  }

  mediaUrl(path: string | null | undefined): string {
    if (!path) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return `${environment.mediaUrl}${path.startsWith('/') ? '' : '/'}${path}`;
  }

  // ── Violation captures helpers ────────────────────────────────────────

  getFileNameFromPath(path: string | null | undefined): string {
    if (!path) return '';
    return path.substring(path.lastIndexOf('/') + 1);
  }

  filterCaptures(files: string[], report: any): string[] {
    if (!files || !report) return [];
    const termId = report.studentIdInCourse?.toLowerCase() ?? '';
    const termSub = report.submissionId?.toLowerCase() ?? '';
    return files.filter(f => {
      const lf = f.toLowerCase();
      return (termId && lf.includes(termId)) || (termSub && lf.includes(termSub));
    });
  }

  loadCaptureImage(fileName: string): void {
    const existing = this.violationCapturesMap()[fileName];
    if (existing?.url || existing?.loading) return;

    this.violationCapturesMap.update(m => ({
      ...m,
      [fileName]: { url: '', loading: true, error: false }
    }));

    this.classworkApi.downloadViolationCapture(this.courseId, this.quizId, fileName).subscribe({
      next: (blob) => {
        const objectUrl = URL.createObjectURL(blob);
        this.violationCapturesMap.update(m => ({
          ...m,
          [fileName]: { url: objectUrl, loading: false, error: false }
        }));
        this.cdr.markForCheck();
      },
      error: () => {
        this.violationCapturesMap.update(m => ({
          ...m,
          [fileName]: { url: '', loading: false, error: true }
        }));
        this.cdr.markForCheck();
      }
    });
  }

  downloadCapture(fileName: string): void {
    const item = this.violationCapturesMap()[fileName];
    if (item?.url) {
      const a = document.createElement('a');
      a.href = item.url;
      a.download = fileName;
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
    } else {
      this.classworkApi.downloadViolationCapture(this.courseId, this.quizId, fileName).subscribe({
        next: (blob) => {
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = fileName;
          document.body.appendChild(a);
          a.click();
          document.body.removeChild(a);
          URL.revokeObjectURL(url);
        },
        error: () => {
          this.notif.error('Failed to download violation capture.');
        }
      });
    }
  }

  cleanupViolationCaptures(): void {
    const map = this.violationCapturesMap();
    Object.values(map).forEach(item => {
      if (item && item.url) {
        URL.revokeObjectURL(item.url);
      }
    });
    this.violationCapturesMap.set({});
  }

  getLabelFromFileName(fileName: string): string {
    const fn = fileName.toUpperCase();
    if (fn.includes('OBJECT_DETECTED') || fn.includes('OBJECT')) return 'Prohibited Object';
    if (fn.includes('PHONE') || fn.includes('MOBILE')) return 'Mobile Phone Detected';
    if (fn.includes('MOUTH_MOVING') || fn.includes('SPEAKING') || fn.includes('TALK')) return 'Mouth Moving / Speaking';
    if (fn.includes('NO_FACE') || fn.includes('FACE_MISSING') || fn.includes('FACE_NOT_FOUND')) return 'Student Face Missing';
    if (fn.includes('MULTIPLE_FACES') || fn.includes('PEOPLE')) return 'Multiple Faces Detected';
    if (fn.includes('LOOKING_AWAY') || fn.includes('GAZE')) return 'Looking Away from Screen';
    if (fn.includes('TAB_SWITCH') || fn.includes('FOCUS_LOST')) return 'Browser Tab Switched';

    const parts = fileName.split('_');
    if (parts.length > 0) {
      const prefix = parts[0];
      if (prefix && isNaN(Number(prefix))) {
        return this.formatLabel(prefix);
      }
    }
    return 'Violation Screenshot';
  }

  updateScreenshotsList(report: any, files: string[]): void {
    const list: { fileName: string; label: string; time?: string }[] = [];
    const addedFiles = new Set<string>();

    // 1. Process files referenced in report.detectedObjects first
    if (report && report.detectedObjects) {
      const objects = this.getDetectedObjects(report.detectedObjects);
      objects.forEach(obj => {
        if (obj.imagePath) {
          const fn = this.getFileNameFromPath(obj.imagePath);
          if (fn && !addedFiles.has(fn)) {
            list.push({
              fileName: fn,
              label: obj.label || this.getLabelFromFileName(fn),
              time: obj.formattedTime
            });
            addedFiles.add(fn);
            this.loadCaptureImage(fn);
          }
        }
      });
    }

    // 2. Process any other files in filteredViolationCaptures that weren't in detectedObjects
    if (files && files.length > 0 && report) {
      const filtered = this.filterCaptures(files, report);
      filtered.forEach(fn => {
        if (!addedFiles.has(fn)) {
          list.push({
            fileName: fn,
            label: this.getLabelFromFileName(fn),
            time: undefined
          });
          addedFiles.add(fn);
          this.loadCaptureImage(fn);
        }
      });
    }

    this.cheatingScreenshots.set(list);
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

    // Validate score boundaries (0 - question max points or 2147483647 max)
    const q = this.questions().find(x => x.questionId === questionId);
    const maxPoints = q?.points ?? 2147483647;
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

    // Validate score boundaries (0 - quizTotalPoints or 2147483647 max)
    const maxPoints = this.quizTotalPoints() ?? 2147483647;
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
      next: () => {
        this.publishLoading.set(false);
        this.notif.success('Grades published successfully.');
        this.cdr.markForCheck();
      },
      error: (err) => {
        this.publishLoading.set(false);
        const errMsg = err?.error?.message ?? err?.message ?? 'Failed to publish grades.';
        this.notif.error(errMsg);
        this.cdr.markForCheck();
      }
    });
  }
}
