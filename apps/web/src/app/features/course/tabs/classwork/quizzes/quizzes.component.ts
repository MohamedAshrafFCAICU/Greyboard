import {
  Component, Input, Output, EventEmitter,
  OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, ValidatorFn, AbstractControl, ValidationErrors } from '@angular/forms';
import { Router } from '@angular/router';
import { Subject, takeUntil, filter } from 'rxjs';

import { ClassworkStateService } from '../../../services/classwork-state.service';
import { CourseStateService } from '../../../services/course-state.service';
import {
  QuizData, QuizType, QuestionType,
  CreateOrUpdateQuizRequest, QuizQuestion, QuizQuestionOption,
  GetAllQuizzesResponse, QuizDetailData
} from '../../../models/classwork.model';
import { UserRole } from '../../../models/course.model';
import { environment } from '@env';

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
  imagePreviewUrl?: string | null;
  imageError?: string;
  correctOptionIndex?: number;
  existingAttachmentPath?: string | null;
}

@Component({
  selector: 'app-quizzes',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './quizzes.component.html',
  styleUrl: './quizzes.component.css'
})
export class QuizzesComponent implements OnInit, OnDestroy {
  @Input() courseId = '';
  @Output() countChange = new EventEmitter<number>();

  private readonly classworkState = inject(ClassworkStateService);
  private readonly courseState    = inject(CourseStateService);
  private readonly fb             = inject(FormBuilder);
  private readonly router         = inject(Router);
  private readonly cdr            = inject(ChangeDetectorRef);
  private readonly destroy$       = new Subject<void>();

  readonly quizzes$ = this.classworkState.quizzes$;
  readonly loading$ = this.classworkState.loading$;
  readonly error$   = this.classworkState.error$;

  userRole = signal<UserRole | null>(null);
  expandedQuizIds = signal<Set<string>>(new Set());

  showFormModal   = signal(false);
  showCheatConfirmModal = signal(false);
  isEditMode      = signal(false);
  editingQuizId   = signal<string | null>(null);
  formSubmitting  = signal(false);
  formError       = signal('');
  scoreRisk       = signal<number | null>(null);
  pointsMismatchError = signal('');
  quizForm!: FormGroup;

  // Local questions state (managed separately from FormArray for flexibility)
  formQuestions = signal<QuizFormQuestion[]>([]);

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


  private isSubmitted(quiz: QuizData): boolean {
    const s = (quiz.submissionStatus ?? '').toLowerCase().trim();
    return s === 'submitted';
  }

  startQuiz(quiz: QuizData): void {
    if (quiz.status !== 'Launched') return;
    if (this.isSubmitted(quiz)) return;
    if (sessionStorage.getItem(`quiz_used_${quiz.id}`) === 'true') return;

    const routeUrl = this.router.serializeUrl(
      this.router.createUrlTree(['/courses', this.courseId, 'quizzes', quiz.id, 'take'])
    );
    sessionStorage.setItem(`quiz_launch_${quiz.id}`, 'true');
    sessionStorage.setItem(`quiz_used_${quiz.id}`, 'true');
    window.open(routeUrl, '_blank');
  }

  showSubmissions(quiz: QuizData): void {
    this.router.navigate(['/courses', this.courseId, 'classwork', 'quizzes', quiz.id, 'submissions'],
      { state: { quizTitle: quiz.title, enableCheatDetection: quiz.enableCheatDetection } });
  }

  hasAlreadyAttempted(quiz: QuizData): boolean {
    return this.isSubmitted(quiz) || sessionStorage.getItem(`quiz_used_${quiz.id}`) === 'true';
  }

  getStudentQuizState(quiz: QuizData): 'upcoming' | 'active' | 'ended' | 'submitted' | 'session_ended' {
    const status = (quiz.status ?? '').toLowerCase().trim();
    const submission = (quiz.submissionStatus ?? '').toLowerCase().trim();

    if (submission === 'submitted') return 'submitted';
    if (status === 'ended' || status === 'expired' || status === 'closed') return 'ended';
    if (status === 'launched' || status === 'active' || status === 'inprogress') {
      if (sessionStorage.getItem(`quiz_used_${quiz.id}`) === 'true') return 'session_ended';
      return 'active';
    }
    // Not launched yet — check start time as fallback
    if (quiz.startDateTime) {
      const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(quiz.startDateTime) ? quiz.startDateTime : quiz.startDateTime + 'Z';
      if (new Date(norm) > new Date()) return 'upcoming';
    }
    return 'upcoming';
  }

  get isCreatorOrInstructor(): boolean {
    return this.userRole() === 'Creator' || this.userRole() === 'Instructor';
  }


  toggleQuiz(id: string): void {
    const s = new Set(this.expandedQuizIds());
    s.has(id) ? s.delete(id) : s.add(id);
    this.expandedQuizIds.set(s);
  }

  isExpanded(id: string): boolean {
    return this.expandedQuizIds().has(id);
  }


  quizTypeBadgeClass(quizType: string): string {
    const t = quizType?.toLowerCase().trim();
    if (t === 'mcqonly' || t === 'mcq' || t === '0') return 'badge-mcq';
    if (t === 'writtenonly' || t === 'written' || t === '1') return 'badge-written';
    if (t === 'mcqwritten' || t === 'mixed' || t === 'both' || t === 'mcq+written' || t === '2') return 'badge-mixed';
    return 'badge-mixed';
  }

  quizTypeBadgeLabel(quizType: string): string {
    const t = quizType?.toLowerCase().trim();
    if (t === 'mcqonly' || t === 'mcq' || t === '0') return 'MCQ';
    if (t === 'writtenonly' || t === 'written' || t === '1') return 'Written';
    if (t === 'mcqwritten' || t === 'mixed' || t === 'both' || t === 'mcq+written' || t === '2') return 'MCQ + Written';
    return quizType;
  }


  private buildForm(): void {
    this.quizForm = this.fb.group({
      title:           ['', [Validators.required, Validators.minLength(3), Validators.maxLength(100)]],
      description:     ['', [Validators.maxLength(500)]],
      startDateTime:   ['', [Validators.required]],
      durationMinutes: [null, [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
      totalPoints:     [null, [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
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

  onCheatDetectionToggle(event: Event): void {
    const checkbox = event.target as HTMLInputElement;
    if (checkbox.checked) {
      checkbox.checked = false;
      this.quizForm.patchValue({ enableCheatDetection: false });
      this.showCheatConfirmModal.set(true);
    } else {
      this.quizForm.patchValue({ enableCheatDetection: false });
    }
  }

  confirmEnableCheatDetection(): void {
    this.quizForm.patchValue({ enableCheatDetection: true });
    this.showCheatConfirmModal.set(false);
  }

  cancelEnableCheatDetection(): void {
    this.quizForm.patchValue({ enableCheatDetection: false });
    this.showCheatConfirmModal.set(false);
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
    const q = this.formQuestions()[index];
    if (q?.imagePreviewUrl) URL.revokeObjectURL(q.imagePreviewUrl);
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
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0] ?? null;

    if (!file) return;

    // Validate type
    if (!file.type.startsWith('image/')) {
      this.formQuestions.update(qs => {
        const copy = [...qs];
        copy[qIndex] = { ...copy[qIndex], imageFile: null, imagePreviewUrl: null, imageError: 'Only image files are allowed.' };
        return copy;
      });
      input.value = '';
      return;
    }

    // Validate size (20 MB)
    if (file.size > 20 * 1024 * 1024) {
      this.formQuestions.update(qs => {
        const copy = [...qs];
        copy[qIndex] = { ...copy[qIndex], imageFile: null, imagePreviewUrl: null, imageError: 'Image must be 20 MB or smaller.' };
        return copy;
      });
      input.value = '';
      return;
    }

    const previewUrl = URL.createObjectURL(file);
    this.formQuestions.update(qs => {
      const copy = [...qs];
      copy[qIndex] = { ...copy[qIndex], imageFile: file, imagePreviewUrl: previewUrl, imageError: '', existingAttachmentPath: null };
      return copy;
    });
  }

  removeImage(qIndex: number): void {
    this.formQuestions.update(qs => {
      const copy = [...qs];
      const prev = copy[qIndex].imagePreviewUrl;
      if (prev) URL.revokeObjectURL(prev);
      copy[qIndex] = { ...copy[qIndex], imageFile: null, imagePreviewUrl: null, imageError: '', existingAttachmentPath: null };
      return copy;
    });
  }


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

  private parseQuizTypeEnum(quizType: any): QuizType {
    const t = String(quizType ?? '').toLowerCase().trim();
    if (t === 'writtenonly' || t === 'written' || t === '1') return QuizType.Written;
    if (t === 'mcqwritten' || t === 'mixed' || t === 'both' || t === 'mcq+written' || t === '2') return QuizType.Mixed;
    // numeric fallback
    const n = Number(quizType);
    if (!isNaN(n) && n === 1) return QuizType.Written;
    if (!isNaN(n) && n === 2) return QuizType.Mixed;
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
      const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(iso) ? iso : iso + 'Z';
      const d = new Date(normalized);
      const pad = (n: number) => String(n).padStart(2, '0');
      return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
    } catch { return ''; }
  }

  closeFormModal(): void {
    this.showCheatConfirmModal.set(false);
    this.showFormModal.set(false);
  }


  submitForm(): void {
    this.quizForm.markAllAsTouched();
    this.pointsMismatchError.set('');
    if (this.quizForm.invalid) return;

    // Validate at least one question
    if (!this.formQuestions() || this.formQuestions().length === 0) {
      this.formError.set('You must add at least one question before submitting.');
      return;
    }

    // Validate every question points is positive, integer, and not overflowing
    for (let i = 0; i < this.formQuestions().length; i++) {
      const q = this.formQuestions()[i];
      const pts = Number(q.points);
      if (isNaN(pts) || pts <= 0) {
        this.formError.set(`Question ${i + 1} points must be greater than 0.`);
        return;
      }
      if (!Number.isInteger(pts)) {
        this.formError.set(`Question ${i + 1} points must be a whole number.`);
        return;
      }
      if (pts > 2147483647) {
        this.formError.set(`Question ${i + 1} points cannot exceed 2,147,483,647.`);
        return;
      }
    }

    const v = this.quizForm.value;

    // Validate past date on create only (edit mode allows extending duration or rescheduling)
    if (!this.isEditMode() && new Date(v.startDateTime) < new Date()) {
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

    // Validate question text is not empty
    for (let i = 0; i < this.formQuestions().length; i++) {
      if (!this.formQuestions()[i].questionText?.trim()) {
        this.formError.set(`Question ${i + 1} must have question text.`);
        return;
      }
    }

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


  formatDate(iso: string): string {
    if (!iso) return '—';
    try {
      const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(iso) ? iso : iso + 'Z';
      return new Date(normalized).toLocaleString(undefined, {
        year: 'numeric', month: 'short', day: 'numeric',
        hour: '2-digit', minute: '2-digit', hour12: true
      });
    } catch { return iso; }
  }

  mediaUrl(path: string | null | undefined): string {
    if (!path) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return `${environment.mediaUrl}${path.startsWith('/') ? '' : '/'}${path}`;
  }
}

function integerValidator(): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const v = control.value;
    if (v === null || v === '' || v === undefined) return null;
    return Number.isInteger(Number(v)) ? null : { notInteger: true };
  };
}
