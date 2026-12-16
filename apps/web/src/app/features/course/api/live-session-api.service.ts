import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import { ApiResponse } from '../../../shared/models/api-response.model';
import {
  CreateLiveSessionRequest,
  JoinLiveSessionApiResponse,
  LiveSessionApiResponse,
  LiveSessionListApiResponse,
  LiveSessionViolationsApiResponse,
  ReportLiveSessionViolationRequest
} from '../models/live-session.model';

@Injectable({
  providedIn: 'root'
})
export class LiveSessionApiService {
  private readonly http = inject(HttpClient);

  private baseUrl(courseId: string): string {
    return `${environment.apiUrl}/courses/${courseId}/live-sessions`;
  }

  getClientPlatform(): string {
    return window.greyboardDesktop?.isProtectedDesktop ? 'ElectronDesktop' : 'Web';
  }

  getSessions(courseId: string): Observable<LiveSessionListApiResponse> {
    return this.http.get<LiveSessionListApiResponse>(this.baseUrl(courseId));
  }

  createSession(courseId: string, request: CreateLiveSessionRequest): Observable<LiveSessionApiResponse> {
    return this.http.post<LiveSessionApiResponse>(this.baseUrl(courseId), request);
  }

  startSession(courseId: string, sessionId: string): Observable<LiveSessionApiResponse> {
    return this.http.post<LiveSessionApiResponse>(`${this.baseUrl(courseId)}/${sessionId}/start`, {});
  }

  endSession(courseId: string, sessionId: string): Observable<LiveSessionApiResponse> {
    return this.http.post<LiveSessionApiResponse>(`${this.baseUrl(courseId)}/${sessionId}/end`, {});
  }

  deleteSession(courseId: string, sessionId: string): Observable<ApiResponse> {
    return this.http.delete<ApiResponse>(`${this.baseUrl(courseId)}/${sessionId}`);
  }

  joinSession(courseId: string, sessionId: string): Observable<JoinLiveSessionApiResponse> {
    const clientPlatform = this.getClientPlatform();
    const headers = new HttpHeaders({ 'X-Greyboard-Client': clientPlatform });
    return this.http.post<JoinLiveSessionApiResponse>(
      `${this.baseUrl(courseId)}/${sessionId}/join`,
      { clientPlatform },
      { headers }
    );
  }

  reportViolation(
    courseId: string,
    sessionId: string,
    request: ReportLiveSessionViolationRequest
  ): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl(courseId)}/${sessionId}/violations`, request);
  }

  getViolations(courseId: string, sessionId: string): Observable<LiveSessionViolationsApiResponse> {
    return this.http.get<LiveSessionViolationsApiResponse>(`${this.baseUrl(courseId)}/${sessionId}/violations`);
  }
}
