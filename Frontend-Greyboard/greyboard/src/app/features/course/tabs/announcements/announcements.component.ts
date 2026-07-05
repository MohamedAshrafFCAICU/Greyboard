import { Component, inject, OnInit, OnDestroy, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule, NgTemplateOutlet } from '@angular/common';
import { FormBuilder, FormGroup, Validators, ReactiveFormsModule } from '@angular/forms';
import { Subject, takeUntil, combineLatest } from 'rxjs';
import { AnnouncementStateService } from '../../services/announcement-state.service';
import { CourseStateService } from '../../services/course-state.service';
import { AuthService } from '../../../../core/auth/auth.service';
import { AnnouncementData, AnnouncementDetailData, AttachmentData, CommentData, CreateAnnouncementRequest, UpdateAnnouncementRequest } from '../../models/announcement.model';
import { UserRole } from '../../models/course.model';

@Component({
  selector: 'app-announcements',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, NgTemplateOutlet],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './announcements.component.html',
  styleUrl: './announcements.component.css'
})
export class AnnouncementsComponent implements OnInit, OnDestroy {
  private readonly announcementState = inject(AnnouncementStateService);
  private readonly courseState = inject(CourseStateService);
  private readonly authService = inject(AuthService);
  private readonly fb = inject(FormBuilder);
  private readonly cdr = inject(ChangeDetectorRef);
  private destroy$ = new Subject<void>();

  announcements: AnnouncementData[] = [];
  announcementDetails: { [announcementId: string]: AnnouncementDetailData } = {};
  loading = false;
  currentUserId = '';
  currentUserFullName = '';
  currentUserRole: UserRole | null = null;
  courseId = '';

  // Modal states
  showAnnouncementModal = false;
  isEditMode = false;
  editingAnnouncementId: string | null = null;
  announcementForm: FormGroup;

  // Delete modals
  showDeleteAnnouncementModal = false;
  deletingAnnouncement: AnnouncementData | null = null;
  showDeleteCommentModal = false;
  deletingComment: { announcementId: string; commentId: string } | null = null;

  // Expanded states
  expandedAnnouncements = new Set<string>();
  expandedComments = new Set<string>();
  
  // Comments
  announcementComments: { [announcementId: string]: CommentData[] } = {};
  commentsLoadingMap: { [announcementId: string]: boolean } = {};
  commentForms: { [announcementId: string]: FormGroup } = {};
  replyForms: { [commentId: string]: FormGroup } = {};
  editCommentForms: { [commentId: string]: FormGroup } = {};
  activeReply: string | null = null;
  editingComment: string | null = null;
  collapsedReplies = new Set<string>(); // tracks which comment's reply threads are collapsed

  // Selected files for announcement
  selectedFiles: File[] = [];
  existingAttachments: AttachmentData[] = [];
  attachmentsToRemove: string[] = [];

  constructor() {
    this.announcementForm = this.fb.group({
      title: ['', [Validators.required, Validators.minLength(3), Validators.maxLength(256)]],
      content: ['', [Validators.required, Validators.maxLength(10000)]],
      isPinned: [false],
      allowComments: [true]
    });

    // Add real-time validation for max length
    this.announcementForm.get('title')?.valueChanges.subscribe(value => {
      if (value && value.length > 256) {
        this.announcementForm.get('title')?.setValue(value.substring(0, 256), { emitEvent: false });
      }
    });

    this.announcementForm.get('content')?.valueChanges.subscribe(value => {
      if (value && value.length > 10000) {
        this.announcementForm.get('content')?.setValue(value.substring(0, 10000), { emitEvent: false });
      }
    });
  }

  ngOnInit(): void {
    // Get current user — decode JWT to extract the userId (sub claim)
    this.authService.currentUser.pipe(takeUntil(this.destroy$)).subscribe(user => {
      if (user?.accessToken) {
        try {
          const payload = JSON.parse(atob(user.accessToken.split('.')[1]));
          // ASP.NET Core Identity encodes userId under multiple possible claim keys
          this.currentUserId =
            payload['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'] ||
            payload['sub'] ||
            payload['nameid'] ||
            payload['nameidentifier'] ||
            payload['uid'] ||
            payload['userId'] ||
            '';
          // Store full name as fallback for canEdit/canDelete comparisons
          this.currentUserFullName = user.userFullName;
        } catch {
          this.currentUserFullName = user.userFullName;
        }
      }
    });

    // Get course and user role
    combineLatest([
      this.courseState.course$,
      this.courseState.userRole$
    ]).pipe(takeUntil(this.destroy$)).subscribe(([course, role]) => {
      if (course) {
        this.courseId = course.courseId;
        this.currentUserRole = role;
        this.announcementState.loadAnnouncements(this.courseId);
      }
    });

    // Subscribe to announcements
    this.announcementState.announcements$.pipe(takeUntil(this.destroy$)).subscribe(announcements => {
      this.announcements = announcements;
      for (const a of announcements) {
        if (!this.expandedAnnouncements.has(a.id)) {
          this.expandedAnnouncements.add(a.id);
          if (a.attachmentCount > 0) {
            this.loadAnnouncementDetails(a.id);
          }
        }
      }
      this.cdr.markForCheck();
    });

    // Subscribe to comments map — updates per-announcement comments reactively
    this.announcementState.commentsMap$.pipe(takeUntil(this.destroy$)).subscribe(map => {
      this.announcementComments = map;
      this.cdr.markForCheck();
    });

    // Subscribe to per-announcement comments loading state
    this.announcementState.commentsLoadingMap$.pipe(takeUntil(this.destroy$)).subscribe(map => {
      this.commentsLoadingMap = map;
      this.cdr.markForCheck();
    });

    // Subscribe to loading
    this.announcementState.loading$.pipe(takeUntil(this.destroy$)).subscribe(loading => {
      this.loading = loading;
      this.cdr.markForCheck();
    });
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  // Check if user is instructor or creator
  get isInstructor(): boolean {
    return this.currentUserRole === 'Creator' || this.currentUserRole === 'Instructor';
  }

  // Toggle announcement expansion
  toggleAnnouncement(announcementId: string): void {
    if (this.expandedAnnouncements.has(announcementId)) {
      this.expandedAnnouncements.delete(announcementId);
    } else {
      this.expandedAnnouncements.add(announcementId);
      // Always re-fetch on open to get latest attachments/details
      this.loadAnnouncementDetails(announcementId);
    }
  }

  isAnnouncementExpanded(announcementId: string): boolean {
    return this.expandedAnnouncements.has(announcementId);
  }

  // Load full announcement details including attachments
  loadAnnouncementDetails(announcementId: string): void {
    this.announcementState.loadAnnouncementById(this.courseId, announcementId);
    this.announcementState.selectedAnnouncement$.pipe(takeUntil(this.destroy$)).subscribe(detail => {
      if (detail && detail.id === announcementId) {
        this.announcementDetails[announcementId] = detail;
        this.cdr.markForCheck();
      }
    });
  }

  // Toggle comments section
  toggleComments(announcementId: string): void {
    if (this.expandedComments.has(announcementId)) {
      this.expandedComments.delete(announcementId);
    } else {
      this.expandedComments.add(announcementId);
      // Always re-fetch on open to get latest comments from all users
      this.loadComments(announcementId);
      // Initialize comment form if not exists
      if (!this.commentForms[announcementId]) {
        this.commentForms[announcementId] = this.fb.group({
          content: ['', [Validators.required, Validators.maxLength(2000)]]
        });
      }
    }
  }

  isCommentsExpanded(announcementId: string): boolean {
    return this.expandedComments.has(announcementId);
  }

  // Load comments — state service updates commentsMap$ which the component subscribes to globally
  loadComments(announcementId: string): void {
    this.announcementState.loadComments(this.courseId, announcementId);
  }

  // Open modal for new announcement
  openNewAnnouncementModal(): void {
    this.isEditMode = false;
    this.editingAnnouncementId = null;
    this.announcementForm.reset({ isPinned: false, allowComments: true });
    this.selectedFiles = [];
    this.existingAttachments = [];
    this.attachmentsToRemove = [];
    this.showAnnouncementModal = true;
  }

  // Open modal for editing announcement
  openEditAnnouncementModal(announcement: AnnouncementData): void {
    this.isEditMode = true;
    this.editingAnnouncementId = announcement.id;
    
    // Load full announcement details
    this.announcementState.loadAnnouncementById(this.courseId, announcement.id);
    this.announcementState.selectedAnnouncement$.pipe(takeUntil(this.destroy$)).subscribe(detail => {
      if (detail && detail.id === announcement.id) {
        this.announcementForm.patchValue({
          title: detail.title,
          content: detail.content,
          isPinned: detail.isPinned,
          allowComments: detail.allowComments
        });
        this.existingAttachments = detail.attachments;
        this.cdr.markForCheck();
      }
    });
    
    this.selectedFiles = [];
    this.attachmentsToRemove = [];
    this.showAnnouncementModal = true;
  }

  closeAnnouncementModal(): void {
    this.showAnnouncementModal = false;
    this.announcementForm.reset();
    this.selectedFiles = [];
    this.existingAttachments = [];
    this.attachmentsToRemove = [];
  }

  // Handle file selection 
  onFilesSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    if (input.files) {
      const newFiles = Array.from(input.files);
      this.selectedFiles = [...this.selectedFiles, ...newFiles];
      // Reset the input so the same file can be re-added if needed
      input.value = '';
    }
  }

  // Remove existing attachment 
  removeExistingAttachment(attachmentId: string): void {
    this.attachmentsToRemove.push(attachmentId);
    this.existingAttachments = this.existingAttachments.filter(a => a.id !== attachmentId);
  }

  // Remove selected file
  removeSelectedFile(index: number): void {
    this.selectedFiles.splice(index, 1);
  }

  // Submit announcement
  submitAnnouncement(): void {
    if (this.announcementForm.invalid) return;

    const formValue = this.announcementForm.value;

    if (this.isEditMode && this.editingAnnouncementId) {
      // Update announcement
      const request: UpdateAnnouncementRequest = {
        Title: formValue.title,
        Content: formValue.content,
        IsPinned: formValue.isPinned,
        AllowComments: formValue.allowComments,
        RemoveAttachmentIds: this.attachmentsToRemove,
        NewAttachments: this.selectedFiles
      };

      this.announcementState.updateAnnouncement(
        this.courseId,
        this.editingAnnouncementId,
        request,
        () => {
          this.announcementState.loadAnnouncements(this.courseId);
          // Invalidate cached detail so it reloads on next expand
          if (this.editingAnnouncementId) {
            delete this.announcementDetails[this.editingAnnouncementId];
          }
          this.closeAnnouncementModal();
        },
        (err) => {
          console.error('Failed to update announcement:', err);
        }
      );
    } else {
      // Create announcement
      const request: CreateAnnouncementRequest = {
        Title: formValue.title,
        Content: formValue.content,
        IsPinned: formValue.isPinned,
        AllowComments: formValue.allowComments,
        Attachments: this.selectedFiles
      };

      this.announcementState.createAnnouncement(
        this.courseId,
        request,
        () => {
          this.announcementState.loadAnnouncements(this.courseId);
          this.closeAnnouncementModal();
        },
        (err) => {
          console.error('Failed to create announcement:', err);
        }
      );
    }
  }

  // Delete announcement
  openDeleteAnnouncementModal(announcement: AnnouncementData): void {
    this.deletingAnnouncement = announcement;
    this.showDeleteAnnouncementModal = true;
  }

  closeDeleteAnnouncementModal(): void {
    this.showDeleteAnnouncementModal = false;
    this.deletingAnnouncement = null;
  }

  confirmDeleteAnnouncement(): void {
    if (!this.deletingAnnouncement) return;

    const announcementId = this.deletingAnnouncement.id;
    this.announcementState.deleteAnnouncement(
      this.courseId,
      announcementId,
      () => {
        this.closeDeleteAnnouncementModal();
      },
      (err) => {
        console.error('Failed to delete announcement:', err);
      }
    );
  }

  // Delete comment
  openDeleteCommentModal(announcementId: string, commentId: string): void {
    this.deletingComment = { announcementId, commentId };
    this.showDeleteCommentModal = true;
  }

  closeDeleteCommentModal(): void {
    this.showDeleteCommentModal = false;
    this.deletingComment = null;
  }

  confirmDeleteComment(): void {
    if (!this.deletingComment) return;

    this.announcementState.deleteComment(
      this.courseId,
      this.deletingComment.announcementId,
      this.deletingComment.commentId,
      () => {
        this.loadComments(this.deletingComment!.announcementId);
        this.closeDeleteCommentModal();
      },
      (err) => {
        console.error('Failed to delete comment:', err);
      }
    );
  }

  // Download attachment
  downloadAttachment(announcementId: string, attachmentId: string, fileName: string): void {
    this.announcementState.downloadAttachment(this.courseId, announcementId, attachmentId, fileName);
  }

  viewAttachment(announcementId: string, attachmentId: string, fileName: string): void {
    this.announcementState.viewAnnouncementAttachment(this.courseId, announcementId, attachmentId, fileName);
  }

  // Add comment
  addComment(announcementId: string): void {
    const form = this.commentForms[announcementId];
    if (!form || form.invalid) return;

    this.announcementState.addComment(
      this.courseId,
      announcementId,
      { Content: form.value.content, ParentCommentId: null },
      () => {
        form.reset();
        this.loadComments(announcementId);
      }
    );
  }

  // Reply to comment
  toggleReply(commentId: string): void {
    if (this.activeReply === commentId) {
      this.activeReply = null;
    } else {
      this.activeReply = commentId;
      if (!this.replyForms[commentId]) {
        this.replyForms[commentId] = this.fb.group({
          content: ['', [Validators.required, Validators.maxLength(2000)]]
        });
      }
    }
  }

  submitReply(announcementId: string, parentCommentId: string): void {
    const form = this.replyForms[parentCommentId];
    if (!form || form.invalid) return;

    this.announcementState.addComment(
      this.courseId,
      announcementId,
      { Content: form.value.content, ParentCommentId: parentCommentId },
      () => {
        form.reset();
        this.activeReply = null;
        this.loadComments(announcementId);
      }
    );
  }

  // Edit comment
  startEditComment(comment: CommentData): void {
    this.editingComment = comment.id;
    this.editCommentForms[comment.id] = this.fb.group({
      content: [comment.content, [Validators.required, Validators.maxLength(2000)]]
    });
  }

  cancelEditComment(): void {
    this.editingComment = null;
  }

  saveEditComment(announcementId: string, commentId: string): void {
    const form = this.editCommentForms[commentId];
    if (!form || form.invalid) return;

    this.announcementState.updateComment(
      this.courseId,
      announcementId,
      commentId,
      { Content: form.value.content },
      () => {
        this.editingComment = null;
        this.loadComments(announcementId);
      }
    );
  }

  // Pin/Unpin comment
  togglePinComment(announcementId: string, comment: CommentData): void {
    if (comment.isPinned) {
      this.announcementState.unpinComment(
        this.courseId,
        announcementId,
        comment.id,
        () => {
          this.loadComments(announcementId);
        }
      );
    } else {
      this.announcementState.pinComment(
        this.courseId,
        announcementId,
        comment.id,
        () => {
          this.loadComments(announcementId);
        }
      );
    }
  }

  // Any user can edit only their own comment
  canEditComment(comment: CommentData): boolean {
    if (this.currentUserId && comment.userId) {
      return comment.userId === this.currentUserId;
    }
    //if fail, compare by display name
    return !!this.currentUserFullName && comment.createdByName === this.currentUserFullName;
  }

  // Owner can delete their own; instructor/creator can delete anyone's
  canDeleteComment(comment: CommentData): boolean {
    return this.canEditComment(comment) || this.isInstructor;
  }

  // Only instructor/creator can pin/unpin
  canPinComment(): boolean {
    return this.isInstructor;
  }

  // Toggle collapse/expand of a comment's reply thread
  toggleReplies(commentId: string): void {
    if (this.collapsedReplies.has(commentId)) {
      this.collapsedReplies.delete(commentId);
    } else {
      this.collapsedReplies.add(commentId);
    }
  }

  areRepliesCollapsed(commentId: string): boolean {
    return this.collapsedReplies.has(commentId);
  }

  // Format file size
  formatFileSize(bytes: number): string {
    if (bytes < 1024) return bytes + ' B';
    if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + ' KB';
    return (bytes / (1024 * 1024)).toFixed(1) + ' MB';
  }

  // Format date — convert to local timezone
  formatDate(dateString: string): string {
    // Ensure the string is parsed as UTC
    const utcString = dateString.endsWith('Z') ? dateString : dateString + 'Z';
    const date = new Date(utcString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMs / 3600000);
    const diffDays = Math.floor(diffMs / 86400000);

    if (diffMins < 1) return 'Just now';
    if (diffMins < 60) return `${diffMins}m ago`;
    if (diffHours < 24) return `${diffHours}h ago`;
    if (diffDays < 7) return `${diffDays}d ago`;

    return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
  }
}
