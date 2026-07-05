import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { AnnouncementApiService } from '../api/announcement-api.service';
import {
  AnnouncementData,
  AnnouncementDetailData,
  CommentData,
  CreateAnnouncementRequest,
  UpdateAnnouncementRequest,
  AddCommentRequest,
  UpdateCommentRequest
} from '../models/announcement.model';

@Injectable({
  providedIn: 'root'
})
export class AnnouncementStateService {
  private readonly announcementApi = inject(AnnouncementApiService);

  private announcementsSubject = new BehaviorSubject<AnnouncementData[]>([]);
  private selectedAnnouncementSubject = new BehaviorSubject<AnnouncementDetailData | null>(null);
  private commentsMapSubject = new BehaviorSubject<{ [announcementId: string]: CommentData[] }>({});
  private commentsLoadingMapSubject = new BehaviorSubject<{ [announcementId: string]: boolean }>({});
  private loadingSubject = new BehaviorSubject<boolean>(false);
  private errorSubject = new BehaviorSubject<string>('');

  announcements$: Observable<AnnouncementData[]> = this.announcementsSubject.asObservable();
  selectedAnnouncement$: Observable<AnnouncementDetailData | null> = this.selectedAnnouncementSubject.asObservable();
  commentsMap$: Observable<{ [announcementId: string]: CommentData[] }> = this.commentsMapSubject.asObservable();
  commentsLoadingMap$: Observable<{ [announcementId: string]: boolean }> = this.commentsLoadingMapSubject.asObservable();
  loading$: Observable<boolean> = this.loadingSubject.asObservable();
  error$: Observable<string> = this.errorSubject.asObservable();

  loadAnnouncements(courseId: string, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.announcementApi.getAnnouncements(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.announcementsSubject.next(response.data);
        }
        if (!silent) {
          this.loadingSubject.next(false);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load announcements:', err);
          const errorMessage = err?.error?.message || 'Failed to load announcements';
          this.errorSubject.next(errorMessage);
          this.announcementsSubject.next([]);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  loadAnnouncementById(courseId: string, announcementId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.getAnnouncementById(courseId, announcementId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.selectedAnnouncementSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load announcement:', err);
        const errorMessage = err?.error?.message || 'Failed to load announcement details';
        this.errorSubject.next(errorMessage);
        this.selectedAnnouncementSubject.next(null);
        this.loadingSubject.next(false);
      }
    });
  }

  createAnnouncement(
    courseId: string,
    request: CreateAnnouncementRequest,
    onSuccess?: (data: AnnouncementData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    // Convert request to FormData
    const formData = new FormData();
    formData.append('Title', request.Title);
    formData.append('Content', request.Content);
    formData.append('IsPinned', request.IsPinned.toString());
    formData.append('AllowComments', request.AllowComments.toString());

    // Append each file
    request.Attachments.forEach((file) => {
      formData.append('Attachments', file, file.name);
    });

    this.announcementApi.createAnnouncement(courseId, formData).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Add new announcement to the list
          const currentAnnouncements = this.announcementsSubject.value;
          this.announcementsSubject.next([response.data, ...currentAnnouncements]);
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to create announcement:', err);
        const errorMessage = err?.error?.message || 'Failed to create announcement';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updateAnnouncement(
    courseId: string,
    announcementId: string,
    request: UpdateAnnouncementRequest,
    onSuccess?: (data: AnnouncementData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    // Convert request to FormData
    const formData = new FormData();
    formData.append('Title', request.Title);
    formData.append('Content', request.Content);
    formData.append('IsPinned', request.IsPinned.toString());
    formData.append('AllowComments', request.AllowComments.toString());

    // Append removed attachment IDs
    request.RemoveAttachmentIds.forEach((id) => {
      formData.append('RemoveAttachmentIds', id);
    });

    // Append new attachments
    request.NewAttachments.forEach((file) => {
      formData.append('NewAttachments', file, file.name);
    });

    this.announcementApi.updateAnnouncement(courseId, announcementId, formData).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Update the announcement in the list
          const currentAnnouncements = this.announcementsSubject.value.map(a =>
            a.id === announcementId ? response.data! : a
          );
          this.announcementsSubject.next(currentAnnouncements);

          // Clear selected announcement to force reload
          this.selectedAnnouncementSubject.next(null);

          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update announcement:', err);
        const errorMessage = err?.error?.message || 'Failed to update announcement';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deleteAnnouncement(
    courseId: string,
    announcementId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.deleteAnnouncement(courseId, announcementId).subscribe({
      next: (response) => {
        if (response.success) {
          // Remove announcement from the list
          const currentAnnouncements = this.announcementsSubject.value.filter(
            a => a.id !== announcementId
          );
          this.announcementsSubject.next(currentAnnouncements);

          // Clear selected announcement if it was the deleted one
          if (this.selectedAnnouncementSubject.value?.id === announcementId) {
            this.selectedAnnouncementSubject.next(null);
          }

          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete announcement:', err);
        const errorMessage = err?.error?.message || 'Failed to delete announcement';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  downloadAttachment(
    courseId: string,
    announcementId: string,
    attachmentId: string,
    fileName: string
  ): void {
    this.announcementApi.downloadAttachment(courseId, announcementId, attachmentId).subscribe({
      next: (blob) => {
        // Create a temporary URL for the blob
        const url = URL.createObjectURL(blob);
        
        // Create a temporary anchor element and trigger download
        const a = document.createElement('a');
        a.href = url;
        a.download = fileName;
        document.body.appendChild(a);
        a.click();
        
        // Cleanup
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
      },
      error: (err) => {
        console.error('Failed to download attachment:', err);
        const errorMessage = err?.error?.message || 'Failed to download attachment';
        this.errorSubject.next(errorMessage);
      }
    });
  }

  viewAnnouncementAttachment(
    courseId: string,
    announcementId: string,
    attachmentId: string,
    fileName: string
  ): void {
    this.announcementApi.downloadAttachment(courseId, announcementId, attachmentId).subscribe({
      next: (blob) => {
        const ext = fileName.split('.').pop()?.toLowerCase() || '';
        const previewable = ['pdf', 'png', 'jpg', 'jpeg', 'gif', 'webp', 'txt', 'mp3', 'wav', 'mp4', 'mov'].includes(ext);
        
        const mimeMap: Record<string, string> = {
          pdf: 'application/pdf',
          txt: 'text/plain',
          jpg: 'image/jpeg', jpeg: 'image/jpeg',
          png: 'image/png', gif: 'image/gif', webp: 'image/webp',
          mp3: 'audio/mpeg', wav: 'audio/wav',
          mp4: 'video/mp4', mov: 'video/quicktime'
        };
        const mimeType = mimeMap[ext] || 'application/octet-stream';
        const cleanBlob = new Blob([blob], { type: mimeType });
        const url = URL.createObjectURL(cleanBlob);

        if (previewable) {
          window.open(url, '_blank');
        } else {
          const a = document.createElement('a');
          a.href = url;
          a.download = fileName;
          a.click();
        }

        setTimeout(() => URL.revokeObjectURL(url), 10000);
      },
      error: (err) => {
        console.error('Failed to view attachment:', err);
        const errorMessage = err?.error?.message || 'Failed to view attachment';
        this.errorSubject.next(errorMessage);
      }
    });
  }


  loadComments(courseId: string, announcementId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    // Set per-announcement loading flag
    const loadingMap = this.commentsLoadingMapSubject.value;
    this.commentsLoadingMapSubject.next({ ...loadingMap, [announcementId]: true });

    this.announcementApi.getComments(courseId, announcementId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const current = this.commentsMapSubject.value;
          this.commentsMapSubject.next({ ...current, [announcementId]: response.data });
        }
        const lm = this.commentsLoadingMapSubject.value;
        this.commentsLoadingMapSubject.next({ ...lm, [announcementId]: false });
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load comments:', err);
        const errorMessage = err?.error?.message || 'Failed to load comments';
        this.errorSubject.next(errorMessage);
        const current = this.commentsMapSubject.value;
        this.commentsMapSubject.next({ ...current, [announcementId]: [] });
        const lm = this.commentsLoadingMapSubject.value;
        this.commentsLoadingMapSubject.next({ ...lm, [announcementId]: false });
        this.loadingSubject.next(false);
      }
    });
  }


  addComment(
    courseId: string,
    announcementId: string,
    request: AddCommentRequest,
    onSuccess?: (data: CommentData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.addComment(courseId, announcementId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to add comment:', err);
        const errorMessage = err?.error?.message || 'Failed to add comment';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updateComment(
    courseId: string,
    announcementId: string,
    commentId: string,
    request: UpdateCommentRequest,
    onSuccess?: (data: CommentData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.updateComment(courseId, announcementId, commentId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update comment:', err);
        const errorMessage = err?.error?.message || 'Failed to update comment';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deleteComment(
    courseId: string,
    announcementId: string,
    commentId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.deleteComment(courseId, announcementId, commentId).subscribe({
      next: (response) => {
        if (response.success) {
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete comment:', err);
        const errorMessage = err?.error?.message || 'Failed to delete comment';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }


  pinComment(
    courseId: string,
    announcementId: string,
    commentId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.pinComment(courseId, announcementId, commentId).subscribe({
      next: (response) => {
        if (response.success) {
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to pin comment:', err);
        const errorMessage = err?.error?.message || 'Failed to pin comment';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  unpinComment(
    courseId: string,
    announcementId: string,
    commentId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.announcementApi.unpinComment(courseId, announcementId, commentId).subscribe({
      next: (response) => {
        if (response.success) {
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to unpin comment:', err);
        const errorMessage = err?.error?.message || 'Failed to unpin comment';
        this.errorSubject.next(errorMessage);
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }
}
