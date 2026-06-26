import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import {
  GetAnnouncementsResponse,
  GetAnnouncementByIdResponse,
  CreateAnnouncementResponse,
  UpdateAnnouncementResponse,
  DeleteAnnouncementResponse,
  GetCommentsResponse,
  AddCommentResponse,
  AddCommentRequest,
  UpdateCommentResponse,
  UpdateCommentRequest,
  DeleteCommentResponse,
  PinCommentResponse,
  UnpinCommentResponse
} from '../models/announcement.model';

@Injectable({
  providedIn: 'root'
})
export class AnnouncementApiService {
  private baseUrl = `${environment.apiUrl}/Course`;

  private readonly http = inject(HttpClient);

  getAnnouncements(courseId: string): Observable<GetAnnouncementsResponse> {
    return this.http.get<GetAnnouncementsResponse>(`${this.baseUrl}/${courseId}/announcements`);
  }

  getAnnouncementById(courseId: string, announcementId: string): Observable<GetAnnouncementByIdResponse> {
    return this.http.get<GetAnnouncementByIdResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}`);
  }

  createAnnouncement(courseId: string, request: FormData): Observable<CreateAnnouncementResponse> {
    return this.http.post<CreateAnnouncementResponse>(`${this.baseUrl}/${courseId}/announcements`, request);
  }

  updateAnnouncement(courseId: string, announcementId: string, request: FormData): Observable<UpdateAnnouncementResponse> {
    return this.http.put<UpdateAnnouncementResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}`, request);
  }

  deleteAnnouncement(courseId: string, announcementId: string): Observable<DeleteAnnouncementResponse> {
    return this.http.delete<DeleteAnnouncementResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}`);
  }

  downloadAttachment(courseId: string, announcementId: string, attachmentId: string): Observable<Blob> {
    return this.http.get(`${this.baseUrl}/${courseId}/announcements/${announcementId}/attachments/${attachmentId}/download`, {
      responseType: 'blob'
    });
  }

  getComments(courseId: string, announcementId: string): Observable<GetCommentsResponse> {
    return this.http.get<GetCommentsResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments`);
  }

  addComment(courseId: string, announcementId: string, request: AddCommentRequest): Observable<AddCommentResponse> {
    return this.http.post<AddCommentResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments`, request);
  }

  updateComment(courseId: string, announcementId: string, commentId: string, request: UpdateCommentRequest): Observable<UpdateCommentResponse> {
    return this.http.put<UpdateCommentResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments/${commentId}`, request);
  }

  deleteComment(courseId: string, announcementId: string, commentId: string): Observable<DeleteCommentResponse> {
    return this.http.delete<DeleteCommentResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments/${commentId}`);
  }

  pinComment(courseId: string, announcementId: string, commentId: string): Observable<PinCommentResponse> {
    return this.http.put<PinCommentResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments/${commentId}/pin`, null);
  }

  unpinComment(courseId: string, announcementId: string, commentId: string): Observable<UnpinCommentResponse> {
    return this.http.put<UnpinCommentResponse>(`${this.baseUrl}/${courseId}/announcements/${announcementId}/comments/${commentId}/unpin`, null);
  }
}
