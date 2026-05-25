import {
  Component, Input, Output, EventEmitter,
  OnInit, OnDestroy, inject, signal
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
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
  private readonly destroy$       = new Subject<void>();

  readonly assignments$ = this.classworkState.assignments$;
  readonly loading$     = this.classworkState.assignmentLoading$;
  readonly error$       = this.classworkState.assignmentError$;

  userRole = signal<UserRole | null>(null);
  expandedIds = signal<Set<string>>(new Set());

  // Cache of loaded assignment details keyed by assignment id
  detailCache = signal<Map<string, AssignmentDetail>>(new Map());
  detailLoading = signal<Set<string>>(new Set());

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

  // ── Delete submission confirm ─────────────────────────────────
  showDeleteSubModal  = signal(false);
  deletingSubItem     = signal<AssignmentListItem | null>(null);
  deleteSubSubmitting = signal(false);
  deleteSubError      = signal('');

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
    }
    this.expandedIds.set(s);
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
      maxPoints:                 [null, [Validators.required, Validators.min(1)]],
      allowLateSubmission:       [false],
      latePenaltyDurationDays:   [null],
      latePenaltyPercentagePerDay: [null],
      checkPlagiarism:           [false],
      plagiarismRiskThreshold:   [null],
      isAutoGraded:              [false],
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
      isAutoGraded: false,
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
          isAutoGraded:              a.isAutoGraded,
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
      dueDate:                   v.dueDate.length === 16 ? `${v.dueDate}:00` : v.dueDate,
      maxPoints:                 Number(v.maxPoints),
      allowLateSubmission:       v.allowLateSubmission,
      latePenaltyDurationDays:   v.allowLateSubmission ? Number(v.latePenaltyDurationDays) : undefined,
      latePenaltyPercentagePerDay: v.allowLateSubmission ? Number(v.latePenaltyPercentagePerDay) : undefined,
      checkPlagiarism:           v.checkPlagiarism,
      plagiarismRiskThreshold:   v.checkPlagiarism ? Number(v.plagiarismRiskThreshold) : undefined,
      isAutoGraded:              v.isAutoGraded,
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
          if (err) { this.submitError.set(err); }
          else { this.closeSubmitModal(); }
        }).unsubscribe();
        sub.unsubscribe();
      }
    });
  }

  // ── Delete submission (student) ───────────────────────────────

  openDeleteSubModal(item: AssignmentListItem): void {
    this.deletingSubItem.set(item);
    this.deleteSubError.set('');
    this.showDeleteSubModal.set(true);
  }

  closeDeleteSubModal(): void { this.showDeleteSubModal.set(false); }

  confirmDeleteSub(): void {
    const item = this.deletingSubItem();
    if (!item) return;
    this.deleteSubSubmitting.set(true);
    this.deleteSubError.set('');
    this.classworkState.deleteSubmission(this.courseId, item.id);

    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.deleteSubSubmitting.set(false);
        this.closeDeleteSubModal();
        sub.unsubscribe();
      }
    });
  }

  // ── Helpers ───────────────────────────────────────────────────

  private toDatetimeLocal(iso: string): string {
    if (!iso) return '';
    try {
      const d = new Date(iso);
      const pad = (n: number) => String(n).padStart(2, '0');
      return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
    } catch { return ''; }
  }

  formatDate(iso: string): string {
    if (!iso) return '—';
    try {
      return new Date(iso).toLocaleString(undefined, {
        year: 'numeric', month: 'short', day: 'numeric',
        hour: '2-digit', minute: '2-digit'
      });
    } catch { return iso; }
  }

  formatFileSize(bytes: number): string {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  isPastDue(dueDate: string): boolean {
    return new Date(dueDate) < new Date();
  }
}
