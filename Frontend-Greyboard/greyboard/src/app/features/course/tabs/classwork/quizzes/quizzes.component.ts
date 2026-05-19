import {
  Component, Input, Output, EventEmitter,
  OnInit, OnDestroy, inject, signal
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { Subject, takeUntil, filter } from 'rxjs';

import { ClassworkStateService } from '../../../services/classwork-state.service';
import { CourseStateService } from '../../../services/course-state.service';
import {
  QuizData, QuizType, QuestionType,
  CreateOrUpdateQuizRequest, QuizQuestion, QuizQuestionOption,
  GetAllQuizzesResponse, QuizDetailData
} from '../../../models/classwork.model';
import { UserRole } from '../../../models/course.model';

interface QuizFormOption {
  optionText: string;
  isCorrect: boolean;
}

interface QuizFormQuestion {
  questionType: QuestionType;
  points: number;
  questionText: string;
  correctAnswer?: string;
  options: QuizFormOption[];
  imageFile?: File | null;
  correctOptionIndex?: number;
  existingAttachmentPath?: string | null;
}

@Component({
  selector: 'app-quizzes',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './quizzes.component.html',
  styleUrl: './quizzes.component.css'
})
export class QuizzesComponent implements OnInit, OnDestroy {
  @Input() courseId = '';
  @Output() countChange = new EventEmitter<number>();

  private readonly classworkState = inject(ClassworkStateService);
  private readonly courseState    = inject(CourseStateService);
  private readonly fb             = inject(FormBuilder);
  private readonly destroy$       = new Subject<void>();

  readonly quizzes$ = this.classworkState.quizzes$;
  readonly loading$ = this.classworkState.loading$;
  readonly error$   = this.classworkState.error$;

  userRole = signal<UserRole | null>(null);
  expandedQuizIds = signal<Set<string>>(new Set());

  // ── Create / Edit modal ───────────────────────────────────────
  showFormModal   = signal(false);
  isEditMode      = signal(false);
  editingQuizId   = signal<string | null>(null);
  formSubmitting  = signal(false);
  formError       = signal('');
  scoreRisk       = signal<number | null>(null);
  pointsMismatchError = signal('');
  quizForm!: FormGroup;

  // Local questions state (managed separately from FormArray for flexibility)
  formQuestions = signal<QuizFormQuestion[]>([]);

  // ── Delete confirm ────────────────────────────────────────────
  showDeleteModal   = signal(false);
  deletingQuiz      = signal<QuizData | null>(null);
  deleteSubmitting  = signal(false);
  deleteError       = signal('');

  // Expose enums to template
  readonly QuizType     = QuizType;
  readonly QuestionType = QuestionType;

  ngOnInit(): void {
    this.classworkState.loadQuizzes(this.courseId);

    this.quizzes$
      .pipe(takeUntil(this.destroy$))
      .subscribe((res: GetAllQuizzesResponse | null) => {
        if (res?.data) this.countChange.emit(res.data.length);
      });

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.buildForm();
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  get isCreatorOrInstructor(): boolean {
    return this.userRole() === 'Creator' || this.userRole() === 'Instructor';
  }

  // ── Quiz card expand/collapse ─────────────────────────────────

  toggleQuiz(id: string): void {
    const s = new Set(this.expandedQuizIds());
    s.has(id) ? s.delete(id) : s.add(id);
    this.expandedQuizIds.set(s);
  }

  isExpanded(id: string): boolean {
    return this.expandedQuizIds().has(id);
  }

  // ── Badge helpers ─────────────────────────────────────────────

  quizTypeBadgeClass(quizType: string): string {
    const t = quizType?.toLowerCase().trim();
    if (t === 'mcq' || t === '0')     return 'badge-mcq';
    if (t === 'written' || t === '1') return 'badge-written';
    return 'badge-mixed';
  }

  quizTypeBadgeLabel(quizType: string): string {
    const t = quizType?.toLowerCase().trim();
    if (t === 'mcq' || t === '0')     return 'MCQ';
    if (t === 'written' || t === '1') return 'Written';
    if (t === 'mixed' || t === 'both' || t === 'mcq+written' || t === 'mcqwritten' || t === '2') return 'MCQ + Written';
    return quizType; // fallback: show raw value for debugging
  }

  // ── Form builder ──────────────────────────────────────────────

  private buildForm(): void {
    this.quizForm = this.fb.group({
      title:           ['', [Validators.required, Validators.minLength(3), Validators.maxLength(100)]],
      description:     ['', [Validators.maxLength(500)]],
      startDateTime:   ['', [Validators.required]],
      durationMinutes: [null, [Validators.required, Validators.min(1)]],
      totalPoints:     [null, [Validators.required, Validators.min(1)]],
      quizType:        [QuizType.MCQ],
      randomizeQuestions:                    [false],
      showCorrectAnswers:                    [false],
      enableAutoGradingForWrittenQuestions:  [false],
      enableCheatDetection:                  [false],
    });
  }

  get f() { return this.quizForm.controls; }

  get selectedQuizType(): QuizType {
    return this.quizForm.get('quizType')?.value ?? QuizType.MCQ;
  }

  get enableCheatDetectionValue(): boolean {
    return !!this.quizForm.get('enableCheatDetection')?.value;
  }

  get questionsPointsSum(): number {
    return this.formQuestions().reduce((sum, q) => sum + (Number(q.points) || 0), 0);
  }

  setQuizType(type: QuizType): void {
    this.quizForm.patchValue({ quizType: type });
    // Sync question types when switching to non-mixed
    if (type !== QuizType.Mixed) {
      const qt = type === QuizType.MCQ ? QuestionType.MCQ : QuestionType.Written;
      this.formQuestions.update(qs => qs.map(q => ({ ...q, questionType: qt })));
    }
  }

  // ── Questions management ──────────────────────────────────────

  addQuestion(): void {
    const qt = this.selectedQuizType === QuizType.Written
      ? QuestionType.Written
      : QuestionType.MCQ;
    this.formQuestions.update(qs => [...qs, {
      questionType: qt,
      points: 1,
      questionText: '',
      correctAnswer: '',
      options: [
        { optionText: '', isCorrect: false },
        { optionText: '', isCorrect: false }
      ],
      imageFile: null
    }]);
  }

  removeQuestion(index: number): void {
    this.formQuestions.update(qs => qs.filter((_, i) => i !== index));
  }

  setQuestionType(index: number, type: QuestionType): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      copy[index] = { ...copy[index], questionType: type };
      return copy;
    });
  }

  setQuestionField(index: number, field: keyof QuizFormQuestion, value: unknown): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      copy[index] = { ...copy[index], [field]: value };
      return copy;
    });
  }

  addOption(qIndex: number): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      copy[qIndex] = {
        ...copy[qIndex],
        options: [...copy[qIndex].options, { optionText: '', isCorrect: false }]
      };
      return copy;
    });
  }

  setOption(qIndex: number, oIndex: number, value: string): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      const opts = copy[qIndex].options.map((o, i) =>
        i === oIndex ? { ...o, optionText: value } : o
      );
      copy[qIndex] = { ...copy[qIndex], options: opts };
      return copy;
    });
  }

  selectOption(qIndex: number, oIndex: number): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      const current = copy[qIndex].correctOptionIndex;
      copy[qIndex] = {
        ...copy[qIndex],
        correctOptionIndex: current === oIndex ? undefined : oIndex
      };
      return copy;
    });
  }

  onImageSelected(qIndex: number, event: Event): void {
    const file = (event.target as HTMLInputElement).files?.[0] ?? null;
    this.formQuestions.update(qs => {
      const copy = [...qs];
      copy[qIndex] = { ...copy[qIndex], imageFile: file, existingAttachmentPath: null };
      return copy;
    });
  }

  // ── Open Create modal ─────────────────────────────────────────

  openCreateModal(): void {
    this.isEditMode.set(false);
    this.editingQuizId.set(null);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.pointsMismatchError.set('');
    this.scoreRisk.set(null);
    this.quizForm.reset({
      quizType: QuizType.MCQ,
      randomizeQuestions: false,
      showCorrectAnswers: false,
      enableAutoGradingForWrittenQuestions: false,
      enableCheatDetection: false,
    });
    this.formQuestions.set([]);
    this.showFormModal.set(true);
  }

  // ── Open Edit modal ───────────────────────────────────────────

  openEditModal(quiz: QuizData): void {
    this.isEditMode.set(true);
    this.editingQuizId.set(quiz.id);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.pointsMismatchError.set('');
    this.scoreRisk.set(null);
    this.formQuestions.set([]);

    this.classworkState.clearSelectedQuiz();
    this.classworkState.loadQuizById(this.courseId, quiz.id);

    const sub = this.classworkState.selectedQuiz$
      .pipe(
        filter((res): res is NonNullable<typeof res> => !!res?.data),
        takeUntil(this.destroy$)
      )
      .subscribe(res => {
        const q: QuizDetailData = res!.data!;

        // Force reset first so patchValue always triggers change detection
        this.quizForm.reset({
          quizType: QuizType.MCQ,
          randomizeQuestions: false,
          showCorrectAnswers: false,
          enableAutoGradingForWrittenQuestions: false,
          enableCheatDetection: false,
        });
        this.formQuestions.set([]);

        this.quizForm.patchValue({
          title:           q.title,
          description:     q.description ?? '',
          startDateTime:   this.toDatetimeLocal(q.startDateTime),
          durationMinutes: q.durationMinutes,
          totalPoints:     q.totalPoints,
          quizType:        this.parseQuizTypeEnum(q.quizType),
          randomizeQuestions:                   q.randomizeQuestions ?? false,
          showCorrectAnswers:                   q.showCorrectAnswers ?? false,
          enableAutoGradingForWrittenQuestions: q.enableAutoGradingForWrittenQuestions ?? false,
          enableCheatDetection:                 q.enableCheatDetection ?? false,
        });
        this.scoreRisk.set(null);

        const questions: QuizFormQuestion[] = (q.questions ?? []).map(question => ({
          questionType:            this.parseQuestionTypeEnum(question.questionType),
          points:                  question.points,
          questionText:            question.questionText,
          correctAnswer:           question.correctAnswer ?? '',
          correctOptionIndex:      question.correctOptionIndex,
          existingAttachmentPath:  question.attachmentPath ?? null,
          options: (question.options ?? []).map(o => ({
            optionText: o.optionText,
            isCorrect:  o.isCorrect,
          })),
          imageFile: null,
        }));

        setTimeout(() => {
          this.formQuestions.set(questions);
          this.showFormModal.set(true);
          sub.unsubscribe();
        }, 0);
      });
  }

  private parseQuizTypeEnum(quizType: string): QuizType {
    const t = quizType?.toLowerCase().trim();
    if (t === 'written' || t === '1') return QuizType.Written;
    if (t === 'mixed' || t === 'both' || t === 'mcq+written' || t === 'mcqwritten' || t === '2') return QuizType.Mixed;
    return QuizType.MCQ;
  }

  private parseQuestionTypeEnum(questionType: any): QuestionType {
    if (questionType === QuestionType.MCQ || questionType === 0) return QuestionType.MCQ;
    if (questionType === QuestionType.Written || questionType === 1) return QuestionType.Written;
    const t = String(questionType).toLowerCase().trim();
    if (t === 'written' || t === '1') return QuestionType.Written;
    return QuestionType.MCQ;
  }

  private toDatetimeLocal(iso: string): string {
    if (!iso) return '';
    try {
      const d = new Date(iso);
      const pad = (n: number) => String(n).padStart(2, '0');
      return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
    } catch { return ''; }
  }

  closeFormModal(): void {
    this.showFormModal.set(false);
  }

  // ── Submit form ───────────────────────────────────────────────

  submitForm(): void {
    this.quizForm.markAllAsTouched();
    this.pointsMismatchError.set('');
    if (this.quizForm.invalid) return;

    // Validate at least one question
    if (!this.formQuestions() || this.formQuestions().length === 0) {
      this.formError.set('You must add at least one question before submitting.');
      return;
    }

    const v = this.quizForm.value;

    // Validate past date
    if (new Date(v.startDateTime) < new Date()) {
      this.formError.set('Start date and time cannot be in the past.');
      return;
    }

    // Validate total points vs questions sum
    const qSum = this.questionsPointsSum;
    const totalPts = Number(v.totalPoints);
    if (this.formQuestions().length > 0 && qSum !== totalPts) {
      this.pointsMismatchError.set(
        `Total points must equal the sum of all question points. Current questions total: ${qSum}`
      );
      return;
    }
    this.pointsMismatchError.set('');

    // Validate MCQ options are not empty
    for (const q of this.formQuestions()) {
      if (q.questionType === QuestionType.MCQ) {
        const hasEmptyOption = q.options.some(o => !o.optionText?.trim());
        if (hasEmptyOption) {
          this.formError.set('All MCQ options must have text before submitting.');
          return;
        }
      }
    }

    // Validate every MCQ question has a correct option selected
    for (const q of this.formQuestions()) {
      if (q.questionType === QuestionType.MCQ && q.correctOptionIndex === undefined) {
        this.formError.set('All MCQ questions must have one correct answer selected.');
        return;
      }
    }

    // Validate score risk when cheat detection is enabled
    if (v.enableCheatDetection) {
      const risk = this.scoreRisk();
      if (risk === null || risk === undefined || isNaN(risk) || risk < 1 || risk > 100) {
        this.formError.set('Score Risk must be a number between 1 and 100.');
        return;
      }
    }

    const questions: QuizQuestion[] = this.formQuestions().map((q, i) => {
      const base: QuizQuestion = {
        OrderIndex:   i,
        QuestionType: q.questionType,
        Points:       q.points,
        QuestionText: q.questionText,
      };
      if (q.questionType === QuestionType.MCQ) {
        base.CorrectOptionIndex = q.correctOptionIndex;
        base.Options = q.options.map((opt, j): QuizQuestionOption => ({
          OrderIndex: j,
          OptionText: opt.optionText,
          IsCorrect:  false,
        }));
      } else {
        base.CorrectAnswer = q.correctAnswer ?? '';
      }
      return base;
    });

    const attachments = new Map<number, File>();
    this.formQuestions().forEach((q, i) => {
      if (q.imageFile) attachments.set(i, q.imageFile);
    });

    const request: CreateOrUpdateQuizRequest = {
      Title:           v.title.trim(),
      Description:     v.description?.trim() ?? '',
      StartDateTime:   new Date(v.startDateTime).toISOString(),
      DurationMinutes: Number(v.durationMinutes),
      TotalPoints:     Number(v.totalPoints),
      QuizType:        v.quizType,
      RandomizeQuestions:                   v.randomizeQuestions,
      ShowCorrectAnswers:                   v.showCorrectAnswers,
      EnableAutoGradingForWrittenQuestions: v.enableAutoGradingForWrittenQuestions,
      EnableCheatDetection:                 v.enableCheatDetection,
      Questions:   questions,
      Attachments: attachments.size > 0 ? attachments : undefined,
    };

    if (this.isEditMode() && this.editingQuizId()) {
      request.QuizId = this.editingQuizId()!;
    }

    this.formSubmitting.set(true);
    this.formError.set('');

    if (this.isEditMode()) {
      this.classworkState.updateQuiz(this.courseId, request);
    } else {
      this.classworkState.createQuiz(this.courseId, request);
    }

    // Watch loading$ to detect when the operation completes
    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.formSubmitting.set(false);
        this.error$.subscribe(err => {
          if (err) {
            this.formError.set(err);
          } else {
            this.closeFormModal();
          }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Delete ────────────────────────────────────────────────────

  openDeleteModal(quiz: QuizData): void {
    this.deletingQuiz.set(quiz);
    this.deleteError.set('');
    this.showDeleteModal.set(true);
  }

  closeDeleteModal(): void {
    this.showDeleteModal.set(false);
    this.deletingQuiz.set(null);
  }

  confirmDelete(): void {
    const quiz = this.deletingQuiz();
    if (!quiz) return;
    this.deleteSubmitting.set(true);
    this.deleteError.set('');
    this.classworkState.deleteQuiz(this.courseId, quiz.id);

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.deleteSubmitting.set(false);
        this.closeDeleteModal();
        sub.unsubscribe();
      }
    });
  }

  // ── Date formatting ───────────────────────────────────────────

  formatDate(iso: string): string {
    if (!iso) return '—';
    try {
      return new Date(iso).toLocaleString(undefined, {
        year: 'numeric', month: 'short', day: 'numeric',
        hour: '2-digit', minute: '2-digit'
      });
    } catch { return iso; }
  }
}
