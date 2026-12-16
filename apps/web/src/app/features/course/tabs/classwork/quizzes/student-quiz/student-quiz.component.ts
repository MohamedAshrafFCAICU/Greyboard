import {
  Component, OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil, filter, take } from 'rxjs';

import { ClassworkStateService } from '../../../../services/classwork-state.service';
import {
  QuizDetailData, QuizQuestionDetail, QuestionType,
  SubmitQuizRequest, SubmitQuizAnswer
} from '../../../../models/classwork.model';
import { environment } from '@env';
import { NotificationService } from '../../../../../../shared/services/notification.service';

@Component({
  selector: 'app-student-quiz',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './student-quiz.component.html',
  styleUrl: './student-quiz.component.css'
})
export class StudentQuizComponent implements OnInit, OnDestroy {
  private readonly route          = inject(ActivatedRoute);
  private readonly classworkState = inject(ClassworkStateService);
  private readonly notif          = inject(NotificationService);
  private readonly cdr            = inject(ChangeDetectorRef);
  private readonly destroy$       = new Subject<void>();

  readonly QuestionType = QuestionType;

  courseId = '';
  quizId   = '';

  quiz         = signal<QuizDetailData | null>(null);
  loading      = signal(true);
  error        = signal('');
  submitted    = signal(false);
  submitting   = signal(false);
  timeExpired  = signal(false);

  // answers: questionId -> { chosenOptionIndex?, textAnswer? }
  answers = signal<Map<string, { chosenOptionIndex?: number; textAnswer?: string }>>(new Map());

  // Timer
  timeLeft     = signal(0);
  private timerInterval: ReturnType<typeof setInterval> | null = null;
  private quizLoadTime = 0;
  private quizEndTimestampMs = 0;

  // Camera / recording
  private mediaStream: MediaStream | null = null;
  private mediaRecorder: MediaRecorder | null = null;
  private recordedChunks: Blob[] = [];
  private recordedMimeType = 'video/mp4';

  // Tab-leave popup
  showExitPopup = signal(false);
  sessionEnded  = signal(false);
  showProctoringConsent = signal(false);

  // Visibility listener ref
  private visibilityHandler = () => this.onVisibilityChange();

  ngOnInit(): void {
    this.courseId = this.route.snapshot.paramMap.get('courseId') ?? '';
    this.quizId   = this.route.snapshot.paramMap.get('quizId')   ?? '';

    this.classworkState.selectedQuiz$
      .pipe(
        filter(res => !!res?.data),
        takeUntil(this.destroy$)
      )
      .subscribe(res => {
        const q = res!.data!;
        this.quiz.set(q);
        this.loading.set(false);
        if (q.enableCheatDetection) {
          this.showProctoringConsent.set(true);
          this.cdr.markForCheck();
          return;
        }
        this.beginQuizSession(q);
      });

    this.classworkState.error$
      .pipe(takeUntil(this.destroy$))
      .subscribe(err => {
        if (err) { this.error.set(err); this.loading.set(false); }
      });

    this.classworkState.loadQuizById(this.courseId, this.quizId);
  }

  ngOnDestroy(): void {
    this.stopTimer();
    this.stopCamera();
    document.removeEventListener('visibilitychange', this.visibilityHandler);
    this.destroy$.next();
    this.destroy$.complete();
  }


  private computeQuizEndMs(quiz: QuizDetailData): number {
    const durationMs = quiz.durationMinutes * 60 * 1000;
    const fallbackEndMs = this.quizLoadTime + durationMs;

    if (!quiz.startDateTime) return fallbackEndMs;

    const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(quiz.startDateTime)
      ? quiz.startDateTime
      : `${quiz.startDateTime}Z`;
    const startMs = new Date(normalized).getTime();
    if (Number.isNaN(startMs)) return fallbackEndMs;

    return Math.min(fallbackEndMs, startMs + durationMs);
  }

  private startTimer(quiz: QuizDetailData): void {
    this.stopTimer();
    this.quizEndTimestampMs = this.computeQuizEndMs(quiz);

    const updateRemaining = () => {
      const remainingSeconds = Math.max(0, Math.ceil((this.quizEndTimestampMs - Date.now()) / 1000));
      this.timeLeft.set(remainingSeconds);
      this.cdr.markForCheck();

      if (remainingSeconds <= 0) {
        this.stopTimer();
        this.onTimeExpired();
      }
    };

    updateRemaining();
    if (this.timeLeft() > 0) {
      this.timerInterval = setInterval(updateRemaining, 1000);
    }
  }

  private stopTimer(): void {
    if (this.timerInterval !== null) {
      clearInterval(this.timerInterval);
      this.timerInterval = null;
    }
  }

  private onTimeExpired(): void {
    if (this.submitted() || this.submitting() || this.sessionEnded()) return;

    this.timeExpired.set(true);
    this.cdr.markForCheck();

    // Automatically submit whatever answers the student has entered before the grace window ends
    this.submitQuiz(true);
  }

  get formattedTimeLeft(): string {
    const total = Math.max(0, this.timeLeft());
    const mins = Math.floor(total / 60);
    const secs = total % 60;
    return `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
  }

  get quizEndTime(): string {
    if (!this.quizEndTimestampMs) return '';
    return new Date(this.quizEndTimestampMs).toLocaleTimeString(undefined, { hour: '2-digit', minute: '2-digit', hour12: true });
  }

  get isGracePeriodExpired(): boolean {
    if (!this.quizEndTimestampMs) return false;
    const graceEndMs = this.quizEndTimestampMs + 60 * 1000;
    return Date.now() > graceEndMs;
  }


  private beginQuizSession(q: QuizDetailData): void {
    this.quizLoadTime = Date.now();
    this.startTimer(q);
    document.addEventListener('visibilitychange', this.visibilityHandler);
  }

  async acceptProctoringConsent(): Promise<void> {
    const q = this.quiz();
    if (!q) return;
    this.showProctoringConsent.set(false);
    this.cdr.markForCheck();
    const ok = await this.initCamera();
    if (!ok) return;
    this.beginQuizSession(q);
    this.cdr.markForCheck();
  }

  cancelProctoringConsent(): void {
    this.stopCamera();
    this.stopTimer();
    document.removeEventListener('visibilitychange', this.visibilityHandler);
    window.close();
  }

  private async initCamera(): Promise<boolean> {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: {
          width: { ideal: 640, max: 640 },
          height: { ideal: 360, max: 480 },
          frameRate: { ideal: 15, max: 20 }
        },
        audio: false
      });
      this.mediaStream = stream;
      this.startRecording(stream);
      return true;
    } catch {
      this.notif.error('Camera access is required for this quiz.');
      this.stopCamera();
      window.close();
      return false;
    }
  }

  private startRecording(stream: MediaStream): void {
    this.recordedChunks = [];

    // Prefer MP4 (supported in modern Chrome/Edge 114+), fall back to WebM
    const mp4Type = 'video/mp4;codecs=avc1';
    const webmType = 'video/webm';
    const mimeType = MediaRecorder.isTypeSupported(mp4Type) ? mp4Type : webmType;
    this.recordedMimeType = mimeType.split(';')[0]; // store base MIME

    try {
      this.mediaRecorder = new MediaRecorder(stream, {
        mimeType,
        videoBitsPerSecond: 350_000 // ~2.5 MB/min: crisp for AI proctoring, fast upload on auto-submit
      });
      this.mediaRecorder.ondataavailable = (e) => {
        if (e.data.size > 0) this.recordedChunks.push(e.data);
      };
      this.mediaRecorder.start(1000);
    } catch {
      // Recording not supported — continue without it
    }
  }

  private stopCamera(): void {
    if (this.mediaRecorder && this.mediaRecorder.state !== 'inactive') {
      this.mediaRecorder.stop();
    }
    this.mediaStream?.getTracks().forEach(t => t.stop());
    this.mediaStream = null;
  }

  private getRecordedBlob(): Blob | null {
    if (!this.recordedChunks.length) return null;
    return new Blob(this.recordedChunks, { type: this.recordedMimeType });
  }


  private onVisibilityChange(): void {
    if (document.hidden) {
      this.handleCheatExit();
    }
  }

  private handleCheatExit(): void {
    this.stopCamera();
    document.removeEventListener('visibilitychange', this.visibilityHandler);
    this.sessionEnded.set(true);
    this.showExitPopup.set(true);
    // Close the tab after showing the popup briefly
    setTimeout(() => window.close(), 3000);
  }


  setMcqAnswer(questionId: string, optionIndex: number): void {
    const map = new Map(this.answers());
    map.set(questionId, { chosenOptionIndex: optionIndex });
    this.answers.set(map);
  }

  setTextAnswer(questionId: string, text: string): void {
    const map = new Map(this.answers());
    map.set(questionId, { textAnswer: text });
    this.answers.set(map);
  }

  getChosenOption(questionId: string): number | undefined {
    return this.answers().get(questionId)?.chosenOptionIndex;
  }

  getTextAnswer(questionId: string): string {
    return this.answers().get(questionId)?.textAnswer ?? '';
  }


  submitQuiz(isAutoSubmit = false): void {
    if (this.submitting() || this.submitted()) return;
    if (!isAutoSubmit && this.isGracePeriodExpired) return;

    const quiz = this.quiz();
    if (!quiz) return;

    const answersList: SubmitQuizAnswer[] = [];
    for (const q of quiz.questions) {
      const ans = this.answers().get(q.id);
      const hasOption = ans?.chosenOptionIndex !== undefined;
      const trimmedText = ans?.textAnswer?.trim() ?? '';
      if (!hasOption && trimmedText.length === 0) continue;
      const answer: SubmitQuizAnswer = { QuizQuestionId: q.id };
      if (hasOption) answer.ChosenOptionIndex = ans!.chosenOptionIndex;
      if (trimmedText.length > 0) answer.TextAnswer = trimmedText;
      answersList.push(answer);
    }

    if (answersList.length === 0) {
      if (isAutoSubmit) {
        this.stopTimer();
        this.stopCamera();
        document.removeEventListener('visibilitychange', this.visibilityHandler);
        this.timeExpired.set(true);
        this.sessionEnded.set(true);
        this.cdr.markForCheck();
      } else {
        this.error.set('Please answer at least one question before submitting.');
        this.cdr.markForCheck();
      }
      return;
    }

    this.submitting.set(true);
    this.error.set('');
    this.cdr.markForCheck();

    const request: SubmitQuizRequest = { Answers: answersList };

    if (quiz.enableCheatDetection && this.mediaRecorder && this.mediaRecorder.state !== 'inactive') {
      let submittedOnce = false;
      const finishWithRecording = () => {
        if (submittedOnce) return;
        submittedOnce = true;
        // Release camera immediately while uploading the finalized recording
        this.mediaStream?.getTracks().forEach(t => t.stop());
        this.mediaStream = null;
        const blob = this.getRecordedBlob();
        const ext = this.recordedMimeType === 'video/mp4' ? 'mp4' : 'webm';
        if (blob) request.Video = new File([blob], `recording.${ext}`, { type: this.recordedMimeType });
        this.sendSubmission(request, isAutoSubmit);
      };

      this.mediaRecorder.onstop = finishWithRecording;
      try {
        this.mediaRecorder.stop();
      } catch {
        finishWithRecording();
      }
      // Safety fallback in case browser MediaRecorder.onstop never fires
      setTimeout(finishWithRecording, 2000);
    } else {
      this.sendSubmission(request, isAutoSubmit);
    }
  }

  private sendSubmission(request: SubmitQuizRequest, isAutoSubmit = false): void {
    this.classworkState.submitQuiz(this.courseId, this.quizId, request);

    this.classworkState.submitSuccess$
      .pipe(
        filter(result => result !== null),
        take(1),
        takeUntil(this.destroy$)
      )
      .subscribe(success => {
        if (success) {
          this.submitted.set(true);
          this.submitting.set(false);
          this.stopTimer();
          this.stopCamera();
          document.removeEventListener('visibilitychange', this.visibilityHandler);
          this.cdr.markForCheck();
          setTimeout(() => window.close(), 2500);
        } else {
          this.classworkState.error$
            .pipe(take(1), takeUntil(this.destroy$))
            .subscribe(err => {
              if (err) this.error.set(err);
              this.cdr.markForCheck();
            });
          this.submitting.set(false);
          if (isAutoSubmit) {
            this.stopCamera();
            document.removeEventListener('visibilitychange', this.visibilityHandler);
          }
          this.cdr.markForCheck();
        }
      });
  }


  isMcq(qt: any): boolean {
    return qt === QuestionType.MCQ || qt === 0 || String(qt).toLowerCase() === 'mcq';
  }

  isWritten(qt: any): boolean {
    return qt === QuestionType.Written || qt === 1 || String(qt).toLowerCase() === 'written';
  }


  sortedQuestions(questions: QuizQuestionDetail[]): QuizQuestionDetail[] {
    return [...questions].sort((a, b) => a.orderIndex - b.orderIndex);
  }

  mediaUrl(path: string | null | undefined): string {
    if (!path) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return `${environment.mediaUrl}${path.startsWith('/') ? '' : '/'}${path}`;
  }
}
