import {
  Component, Input, Output, EventEmitter,
  OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, ValidatorFn, AbstractControl, ValidationErrors } from '@angular/forms';
import { Router } from '@angular/router';
import { Subject, takeUntil, filter } from 'rxjs';

import { ClassworkStateService } from '../../../services/classwork-state.service';
import { ClassworkApiService } from '../../../api/classwork-api.service';
import { CourseStateService } from '../../../services/course-state.service';
import {
  AssignmentListItem, AssignmentDetail, AssignmentAttachment,
  GetAllAssignmentsResponse
} from '../../../models/classwork.model';
import { UserRole } from '../../../models/course.model';

@Component({
  selector: 'app-assignments',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './assignments.component.html',
  styleUrl: './assignments.component.css'
})
export class AssignmentsComponent implements OnInit, OnDestroy {
  @Input() courseId = '';
  @Output() countChange = new EventEmitter<number>();

  private readonly classworkState = inject(ClassworkStateService);
  private readonly classworkApi   = inject(ClassworkApiService);
  private readonly courseState    = inject(CourseStateService);
  private readonly fb             = inject(FormBuilder);
  private readonly router         = inject(Router);
  private readonly cdr            = inject(ChangeDetectorRef);
  private readonly destroy$       = new Subject<void>();

  readonly assignments$ = this.classworkState.assignments$;
  readonly loading$     = this.classworkState.assignmentLoading$;
  readonly error$       = this.classworkState.assignmentError$;

  userRole = signal<UserRole | null>(null);
  expandedIds = signal<Set<string>>(new Set());

  // Cache of loaded assignment details keyed by assignment id
  detailCache = signal<Map<string, AssignmentDetail>>(new Map());
  detailLoading = signal<Set<string>>(new Set());

  // Student submissions keyed by assignment id
  studentSubmissions = signal<Map<string, any>>(new Map());
  submissionLoading = signal<Set<string>>(new Set());

  // ── Create / Edit modal ───────────────────────────────────────
  showFormModal  = signal(false);
  isEditMode     = signal(false);
  editingId      = signal<string | null>(null);
  formSubmitting = signal(false);
  formError      = signal('');
  assignmentForm!: FormGroup;

  // Existing attachments (edit mode)
  existingAttachments = signal<AssignmentAttachment[]>([]);
  removedAttachmentIds = signal<string[]>([]);
  newAttachmentFiles   = signal<File[]>([]);

  // Submission files (student)
  submissionFiles = signal<File[]>([]);

  // ── Delete confirm ────────────────────────────────────────────
  showDeleteModal  = signal(false);
  deletingItem     = signal<AssignmentListItem | null>(null);
  deleteSubmitting = signal(false);
  deleteError      = signal('');

  // ── Submit modal (student) ────────────────────────────────────
  showSubmitModal    = signal(false);
  submittingItem     = signal<AssignmentListItem | null>(null);
  submitSubmitting   = signal(false);
  submitError        = signal('');

  // ── View my submission modal (student) ────────────────────────
  showMySubmissionModal = signal(false);
  viewingSubmission     = signal<any>(null);
  showDeleteConfirm     = signal(false);
  deletingSubmission    = signal(false);
  deleteSubmissionError = signal('');

  ngOnInit(): void {
    this.classworkState.loadAssignments(this.courseId);

    this.assignments$
      .pipe(takeUntil(this.destroy$))
      .subscribe((res: GetAllAssignmentsResponse | null) => {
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

  get isStudent(): boolean {
    return this.userRole() === 'Student';
  }

  // ── Card expand/collapse ──────────────────────────────────────

  toggleItem(id: string): void {
    const s = new Set(this.expandedIds());
    if (s.has(id)) {
      s.delete(id);
    } else {
      s.add(id);
      // Load detail for attachments if not already cached
      if (!this.detailCache().has(id)) {
        this.detailLoading.update(set => new Set(set).add(id));
        this.classworkApi.getAssignmentById(this.courseId, id).subscribe({
          next: (res) => {
            if (res.data) {
              this.detailCache.update(map => new Map(map).set(id, res.data!));
            }
            this.detailLoading.update(set => { const s2 = new Set(set); s2.delete(id); return s2; });
          },
          error: () => {
            this.detailLoading.update(set => { const s2 = new Set(set); s2.delete(id); return s2; });
          }
        });
      }
      // Load student submission status if student
      if (this.isStudent) {
        this.loadStudentSubmission(id);
      }
    }
    this.expandedIds.set(s);
  }

  loadStudentSubmission(assignmentId: string): void {
    this.submissionLoading.update(set => new Set(set).add(assignmentId));
    this.classworkApi.getMySubmission(this.courseId, assignmentId).subscribe({
      next: (res) => {
        if (res && res.data) {
          this.studentSubmissions.update(map => new Map(map).set(assignmentId, res.data));
        } else {
          // No submission yet
          this.studentSubmissions.update(map => new Map(map).set(assignmentId, null));
        }
        this.submissionLoading.update(set => { const s2 = new Set(set); s2.delete(assignmentId); return s2; });
      },
      error: () => {
        this.submissionLoading.update(set => { const s2 = new Set(set); s2.delete(assignmentId); return s2; });
      }
    });
  }

  isExpanded(id: string): boolean {
    return this.expandedIds().has(id);
  }

  // ── Form builder ──────────────────────────────────────────────

  private buildForm(): void {
    this.assignmentForm = this.fb.group({
      title:                     ['', [Validators.required, Validators.minLength(3), Validators.maxLength(200)]],
      instructions:              [''],
      dueDate:                   ['', [Validators.required]],
      maxPoints:                 [null, [Validators.required, Validators.min(1), Validators.max(2147483647), integerValidator()]],
      allowLateSubmission:       [false],
      latePenaltyDurationDays:   [null, [Validators.min(1), Validators.max(365), integerValidator()]],
      latePenaltyPercentagePerDay: [null, [Validators.min(0), Validators.max(100), integerValidator()]],
      checkPlagiarism:           [false],
      plagiarismRiskThreshold:   [null, [Validators.min(0), Validators.max(100), integerValidator()]],
    });
  }

  get f() { return this.assignmentForm.controls; }

  get allowLateValue(): boolean { return !!this.assignmentForm.get('allowLateSubmission')?.value; }
  get checkPlagiarismValue(): boolean { return !!this.assignmentForm.get('checkPlagiarism')?.value; }

  // ── Open Create modal ─────────────────────────────────────────

  openCreateModal(): void {
    this.isEditMode.set(false);
    this.editingId.set(null);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.existingAttachments.set([]);
    this.removedAttachmentIds.set([]);
    this.newAttachmentFiles.set([]);
    this.assignmentForm.reset({
      allowLateSubmission: false,
      checkPlagiarism: false,
    });
    this.showFormModal.set(true);
  }

  // ── Open Edit modal ───────────────────────────────────────────

  openEditModal(item: AssignmentListItem): void {
    this.isEditMode.set(true);
    this.editingId.set(item.id);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.existingAttachments.set([]);
    this.removedAttachmentIds.set([]);
    this.newAttachmentFiles.set([]);

    this.classworkState.clearSelectedAssignment();
    this.classworkState.loadAssignmentById(this.courseId, item.id);

    const sub = this.classworkState.selectedAssignment$
      .pipe(
        filter((res): res is NonNullable<typeof res> => !!res?.data),
        takeUntil(this.destroy$)
      )
      .subscribe(res => {
        const a: AssignmentDetail = res!.data!;
        this.existingAttachments.set(a.attachments ?? []);
        this.assignmentForm.patchValue({
          title:                     a.title,
          instructions:              a.instructions ?? '',
          dueDate:                   this.toDatetimeLocal(a.dueDate),
          maxPoints:                 a.maxPoints,
          allowLateSubmission:       a.allowLateSubmission,
          latePenaltyDurationDays:   a.latePenaltyDurationDays ?? null,
          latePenaltyPercentagePerDay: a.latePenaltyPercentagePerDay ?? null,
          checkPlagiarism:           a.checkPlagiarism,
          plagiarismRiskThreshold:   a.plagiarismRiskThreshold ?? null,
        });
        setTimeout(() => {
          this.showFormModal.set(true);
          sub.unsubscribe();
        }, 0);
      });
  }

  closeFormModal(): void { this.showFormModal.set(false); }

  // ── Attachment management ─────────────────────────────────────

  onNewAttachmentsSelected(event: Event): void {
    const files = Array.from((event.target as HTMLInputElement).files ?? []);
    this.newAttachmentFiles.update(existing => [...existing, ...files]);
    (event.target as HTMLInputElement).value = '';
  }

  removeNewAttachment(index: number): void {
    this.newAttachmentFiles.update(files => files.filter((_, i) => i !== index));
  }

  removeExistingAttachment(id: string): void {
    this.existingAttachments.update(atts => atts.filter(a => a.id !== id));
    this.removedAttachmentIds.update(ids => [...ids, id]);
  }

  downloadAttachment(assignmentId: string, att: AssignmentAttachment): void {
    this.classworkState.downloadAssignmentAttachment(this.courseId, assignmentId, att.id, att.fileName);
  }

  viewAttachment(assignmentId: string, att: AssignmentAttachment): void {
    this.classworkState.viewAssignmentAttachment(this.courseId, assignmentId, att.id, att.fileName);
  }

  // ── Submit form ───────────────────────────────────────────────

  submitForm(): void {
    this.assignmentForm.markAllAsTouched();
    if (this.assignmentForm.invalid) return;

    const v = this.assignmentForm.value;

    if (new Date(v.dueDate) <= new Date()) {
      this.formError.set('Due date must be in the future.');
      return;
    }

    if (v.allowLateSubmission) {
      if (!v.latePenaltyDurationDays || v.latePenaltyDurationDays < 1) {
        this.formError.set('Late penalty duration is required when late submission is allowed.');
        return;
      }
      if (v.latePenaltyPercentagePerDay === null || v.latePenaltyPercentagePerDay < 0 || v.latePenaltyPercentagePerDay > 100) {
        this.formError.set('Late penalty percentage must be between 0 and 100.');
        return;
      }
    }

    if (v.checkPlagiarism) {
      if (v.plagiarismRiskThreshold === null || v.plagiarismRiskThreshold < 0 || v.plagiarismRiskThreshold > 100) {
        this.formError.set('Plagiarism risk threshold must be between 0 and 100.');
        return;
      }
    }

    this.formSubmitting.set(true);
    this.formError.set('');

    const payload = {
      title:                     v.title.trim(),
      instructions:              v.instructions?.trim() || undefined,
      dueDate:                   new Date(v.dueDate).toISOString(),
      maxPoints:                 Number(v.maxPoints),
      allowLateSubmission:       v.allowLateSubmission,
      latePenaltyDurationDays:   v.allowLateSubmission ? Number(v.latePenaltyDurationDays) : undefined,
      latePenaltyPercentagePerDay: v.allowLateSubmission ? Number(v.latePenaltyPercentagePerDay) : undefined,
      checkPlagiarism:           v.checkPlagiarism,
      plagiarismRiskThreshold:   v.checkPlagiarism ? Number(v.plagiarismRiskThreshold) : undefined,
      isAutoGraded:              false,
    };

    if (this.isEditMode() && this.editingId()) {
      this.classworkState.updateAssignment(this.courseId, this.editingId()!, {
        ...payload,
        newAttachments: this.newAttachmentFiles().length > 0 ? this.newAttachmentFiles() : undefined,
        removeAttachmentIds: this.removedAttachmentIds().length > 0 ? this.removedAttachmentIds() : undefined,
      });
      // Invalidate cached detail so it re-fetches on next expand
      this.detailCache.update(map => { const m = new Map(map); m.delete(this.editingId()!); return m; });
    } else {
      this.classworkState.createAssignment(this.courseId, {
        ...payload,
        attachments: this.newAttachmentFiles().length > 0 ? this.newAttachmentFiles() : undefined,
      });
    }

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.formSubmitting.set(false);
        this.error$.subscribe(err => {
          if (err) { this.formError.set(err); }
          else { this.closeFormModal(); }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Delete assignment ─────────────────────────────────────────

  openDeleteModal(item: AssignmentListItem): void {
    this.deletingItem.set(item);
    this.deleteError.set('');
    this.showDeleteModal.set(true);
  }

  closeDeleteModal(): void {
    this.showDeleteModal.set(false);
    this.deletingItem.set(null);
  }

  confirmDelete(): void {
    const item = this.deletingItem();
    if (!item) return;
    this.deleteSubmitting.set(true);
    this.deleteError.set('');
    this.classworkState.deleteAssignment(this.courseId, item.id);

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.deleteSubmitting.set(false);
        this.closeDeleteModal();
        sub.unsubscribe();
      }
    });
  }

  // ── Submit assignment (student) ───────────────────────────────

  openSubmitModal(item: AssignmentListItem): void {
    this.submittingItem.set(item);
    this.submissionFiles.set([]);
    this.submitError.set('');
    this.showSubmitModal.set(true);
  }

  closeSubmitModal(): void { this.showSubmitModal.set(false); }

  onSubmissionFilesSelected(event: Event): void {
    const files = Array.from((event.target as HTMLInputElement).files ?? []);
    this.submissionFiles.update(existing => [...existing, ...files]);
    (event.target as HTMLInputElement).value = '';
  }

  removeSubmissionFile(index: number): void {
    this.submissionFiles.update(files => files.filter((_, i) => i !== index));
  }

  confirmSubmit(): void {
    if (this.submissionFiles().length === 0) {
      this.submitError.set('At least one file is required for submission.');
      return;
    }
    const item = this.submittingItem();
    if (!item) return;
    this.submitSubmitting.set(true);
    this.submitError.set('');
    this.classworkState.submitAssignment(this.courseId, item.id, this.submissionFiles());

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.submitSubmitting.set(false);
        this.error$.subscribe(err => {
          if (err) { 
            this.submitError.set(err); 
          } else { 
            this.closeSubmitModal();
            // Reload the submission status
            this.loadStudentSubmission(item.id);
          }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Helpers ───────────────────────────────────────────────────

  private toDatetimeLocal(iso: string): string {
    if (!iso) return '';
    try {
      const normalized = /[Zz]$|[+-]\d{2}:\d{2}$/.test(iso) ? iso : iso + 'Z';
      const d = new Date(normalized);
      const pad = (n: number) => String(n).padStart(2, '0');
      return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
    } catch { return ''; }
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

  formatFileSize(bytes: number): string {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  isPastDue(dueDate: string): boolean {
    const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(dueDate) ? dueDate : dueDate + 'Z';
    return new Date(norm) < new Date();
  }

  // ── Show submissions (instructor) ─────────────────────────────────────

  showSubmissions(item: AssignmentListItem): void {
    this.router.navigate(['/courses', this.courseId, 'assignments', item.id, 'submissions'], {
      state: {
        assignmentTitle: item.title,
        assignmentMaxPoints: item.maxPoints,
        assignmentDueDate: item.dueDate,
        checkPlagiarism: item.checkPlagiarism
      }
    });
  }

  // ── Student submission helpers ────────────────────────────────────────

  getMySubmissionStatus(assignmentId: string): any {
    return this.studentSubmissions().get(assignmentId);
  }

  hasSubmitted(assignmentId: string): boolean {
    const sub = this.getMySubmissionStatus(assignmentId);
    return sub && sub.status === 'Submitted';
  }

  canSubmit(item: AssignmentListItem): boolean {
    if (!this.isStudent) return false;
    const sub = this.getMySubmissionStatus(item.id);
    // Can submit if no submission yet, or if past due but late submission allowed
    if (!sub || sub.status === 'Missing') {
      return !this.isPastDue(item.dueDate) || item.allowLateSubmission;
    }
    return false;
  }

  // ── View my submission (student) ──────────────────────────────────

  currentAssignmentItem = signal<AssignmentListItem | null>(null);

  openMySubmissionModal(item: AssignmentListItem): void {
    const sub = this.getMySubmissionStatus(item.id);
    if (sub) {
      this.currentAssignmentItem.set(item);
      this.viewingSubmission.set(sub);
      this.showMySubmissionModal.set(true);
      this.showDeleteConfirm.set(false);
      this.deleteSubmissionError.set('');
      // Clear any general errors
      this.classworkState.clearAssignmentError();
    }
  }

  closeMySubmissionModal(): void {
    this.showMySubmissionModal.set(false);
    this.viewingSubmission.set(null);
    this.currentAssignmentItem.set(null);
    this.showDeleteConfirm.set(false);
    this.deleteSubmissionError.set('');
  }

  canDeleteSubmission(): boolean {
    const item = this.currentAssignmentItem();
    const sub = this.viewingSubmission();
    
    const isGraded = sub?.gradingStatus === 'Graded';
    if (!item || !sub || isGraded) {
      return false;
    }

    const now = new Date();
    const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(item.dueDate) ? item.dueDate : item.dueDate + 'Z';
    const dueDate = new Date(norm);

    // If before due date, can delete
    if (now < dueDate) {
      return true;
    }

    // If past due date and late submission is allowed
    if (item.allowLateSubmission) {
      // Try to get the detail from cache to check late penalty duration
      const detail = this.detailCache().get(item.id);
      if (detail && detail.latePenaltyDurationDays) {
        const lateDeadline = new Date(dueDate);
        lateDeadline.setDate(lateDeadline.getDate() + detail.latePenaltyDurationDays);
        
        // Can delete if within late submission period
        return now < lateDeadline;
      }
      // If we don't have the detail, allow deletion (backend will validate)
      return true;
    }

    // Past due date and no late submission allowed
    return false;
  }

  downloadMySubmissionAttachment(attachmentId: string, fileName: string): void {
    const sub = this.viewingSubmission();
    if (!sub) return;
    this.classworkState.downloadSubmissionAttachment(
      this.courseId,
      sub.assignmentId,
      sub.id,
      attachmentId,
      fileName
    );
  }

  viewMySubmissionAttachment(attachmentId: string, fileName: string): void {
    const sub = this.viewingSubmission();
    if (!sub) return;
    this.classworkState.viewSubmissionAttachment(
      this.courseId,
      sub.assignmentId,
      sub.id,
      attachmentId,
      fileName
    );
  }

  showDeleteConfirmation(): void {
    this.showDeleteConfirm.set(true);
    this.deleteSubmissionError.set('');
  }

  cancelDelete(): void {
    this.showDeleteConfirm.set(false);
    this.deleteSubmissionError.set('');
  }

  confirmDeleteSubmission(): void {
    const sub = this.viewingSubmission();
    if (!sub) return;
    
    this.deletingSubmission.set(true);
    this.deleteSubmissionError.set('');
    this.classworkState.deleteSubmission(this.courseId, sub.assignmentId);
    
    const loadingSub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.deletingSubmission.set(false);
        
        // Check for errors
        this.error$.pipe(takeUntil(this.destroy$)).subscribe(err => {
          if (err) {
            this.deleteSubmissionError.set(err);
          } else {
            this.showDeleteConfirm.set(false);
            this.closeMySubmissionModal();
            // Reload the submission status
            this.loadStudentSubmission(sub.assignmentId);
          }
        }).unsubscribe();
        
        loadingSub.unsubscribe();
      }
    });
  }
}

function integerValidator(): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const v = control.value;
    if (v === null || v === '' || v === undefined) return null;
    return Number.isInteger(Number(v)) ? null : { notInteger: true };
  };
}
