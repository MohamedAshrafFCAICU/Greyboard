import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import {
  GetGradebookResponse,
  GradeActionResponse,
  ReorderGradeItemsRequest
} from '../models/grades.model';

@Injectable({
  providedIn: 'root'
})
export class GradesApiService {

  private readonly baseUrl = `${environment.apiUrl}/course`;
  private readonly http = inject(HttpClient);

  // ── Gradebook ─────────────────────────────────────────────────────────

  getGradebook(courseId: string): Observable<GetGradebookResponse> {
    return this.http.get<GetGradebookResponse>(
      `${this.baseUrl}/${courseId}/gradebook`
    );
  }

  downloadGradebook(courseId: string): Observable<Blob> {
    return this.http.get(
      `${this.baseUrl}/${courseId}/gradebook/download`,
      { responseType: 'blob' }
    );
  }

  importExternalGrades(courseId: string, file: File): Observable<GradeActionResponse> {
    const fd = new FormData();
    fd.append('file', file);
    return this.http.post<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/gradebook/external-grades`,
      fd
    );
  }

  // ── Grade item management ─────────────────────────────────────────────

  reorderGradeItems(courseId: string, request: ReorderGradeItemsRequest): Observable<GradeActionResponse> {
    return this.http.put<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/gradebook/grade-items/reorder`,
      request
    );
  }

  updateGradeItemTotalPoints(courseId: string, gradeItemId: string, totalPoints: number): Observable<GradeActionResponse> {
    return this.http.put<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/gradebook/grade-items/${gradeItemId}/total-points`,
      { totalPoints }
    );
  }

  // ── Grading ───────────────────────────────────────────────────────────

  /** Cell-level grade in gradebook matrix */
  assignGradeByStudent(courseId: string, gradeItemId: string, studentUserId: string, score: number): Observable<GradeActionResponse> {
    return this.http.put<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/gradebook/grade-items/${gradeItemId}/students/${studentUserId}/grade`,
      { score }
    );
  }

  /** Grade an entire assignment or quiz submission */
  gradeSubmission(courseId: string, type: 'assignment' | 'quiz', itemId: string, submissionId: string, score: number): Observable<GradeActionResponse> {
    return this.http.put<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/grades/${type}/${itemId}/submissions/${submissionId}/grade`,
      { score }
    );
  }

  /** Grade individual quiz question answer */
  gradeQuizQuestionAnswer(courseId: string, quizId: string, submissionId: string, answerId: string, score: number): Observable<GradeActionResponse> {
    return this.http.put<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/quiz/${quizId}/submissions/${submissionId}/answers/${answerId}/grade`,
      { score }
    );
  }

  /** Publish grades for a specific grade item */
  publishGrades(courseId: string, type: 'assignment' | 'quiz' | 'attendance', itemId: string): Observable<GradeActionResponse> {
    return this.http.post<GradeActionResponse>(
      `${this.baseUrl}/${courseId}/grades/${type}/${itemId}/publish`,
      {}
    );
  }
}
