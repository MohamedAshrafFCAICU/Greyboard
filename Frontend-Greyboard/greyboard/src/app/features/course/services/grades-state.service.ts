import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, finalize, tap, catchError, throwError, Observable } from 'rxjs';
import { GradesApiService } from '../api/grades-api.service';
import {
  GradebookData,
  GetGradebookResponse,
  ReorderGradeItemEntry
} from '../models/grades.model';

@Injectable({
  providedIn: 'root'
})
export class GradesStateService {

  private readonly gradesApi = inject(GradesApiService);

  // ── State streams ─────────────────────────────────────────────────────

  private gradebookSubject = new BehaviorSubject<GetGradebookResponse | null>(null);
  gradebook$ = this.gradebookSubject.asObservable();

  private loadingSubject = new BehaviorSubject<boolean>(false);
  loading$ = this.loadingSubject.asObservable();

  private errorSubject = new BehaviorSubject<string | null>(null);
  error$ = this.errorSubject.asObservable();

  private successSubject = new BehaviorSubject<string | null>(null);
  success$ = this.successSubject.asObservable();

  // ── Gradebook ─────────────────────────────────────────────────────────

  loadGradebook(courseId: string, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next(null);
    this.gradesApi.getGradebook(courseId)
      .pipe(finalize(() => {
        if (!silent) {
          this.loadingSubject.next(false);
        }
      }))
      .subscribe({
        next: (res) => this.gradebookSubject.next(res),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  downloadGradebook(courseId: string): void {
    this.gradesApi.downloadGradebook(courseId)
      .subscribe({
        next: (blob) => {
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = 'gradebook.xlsx';
          a.click();
          URL.revokeObjectURL(url);
        },
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  importExternalGrades(courseId: string, file: File): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.gradesApi.importExternalGrades(courseId, file)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => {
          this.successSubject.next('External grades imported successfully.');
          this.loadGradebook(courseId);
        },
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  // ── Grade item management ─────────────────────────────────────────────

  reorderGradeItems(courseId: string, items: ReorderGradeItemEntry[]): void {
    this.gradesApi.reorderGradeItems(courseId, { items })
      .subscribe({
        next: () => this.loadGradebook(courseId, true),
        error: (err) => {
          this.errorSubject.next(err.error?.message ?? err.message);
          this.loadGradebook(courseId);
        }
      });
  }

  updateTotalPoints(courseId: string, gradeItemId: string, totalPoints: number): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.gradesApi.updateGradeItemTotalPoints(courseId, gradeItemId, totalPoints)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => {
          this.successSubject.next('Total points updated successfully.');
          this.loadGradebook(courseId);
        },
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  // ── Grading ───────────────────────────────────────────────────────────

  assignGradeByStudent(courseId: string, gradeItemId: string, studentUserId: string, score: number): void {
    this.gradesApi.assignGradeByStudent(courseId, gradeItemId, studentUserId, score)
      .subscribe({
        next: () => this.loadGradebook(courseId),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  gradeSubmission(courseId: string, type: 'assignment' | 'quiz', itemId: string, submissionId: string, score: number): Observable<any> {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    return this.gradesApi.gradeSubmission(courseId, type, itemId, submissionId, score)
      .pipe(
        tap(() => this.successSubject.next('Submission graded successfully.')),
        catchError((err) => {
          this.errorSubject.next(err.error?.message ?? err.message);
          return throwError(() => err);
        }),
        finalize(() => this.loadingSubject.next(false))
      );
  }

  gradeQuizQuestionAnswer(courseId: string, quizId: string, submissionId: string, answerId: string, score: number): Observable<any> {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    return this.gradesApi.gradeQuizQuestionAnswer(courseId, quizId, submissionId, answerId, score)
      .pipe(
        tap(() => this.successSubject.next('Question answer graded successfully.')),
        catchError((err) => {
          this.errorSubject.next(err.error?.message ?? err.message);
          return throwError(() => err);
        }),
        finalize(() => this.loadingSubject.next(false))
      );
  }

  publishGrades(courseId: string, type: 'assignment' | 'quiz' | 'attendance', itemId: string): Observable<any> {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    return this.gradesApi.publishGrades(courseId, type, itemId)
      .pipe(
        tap(() => this.successSubject.next('Grades published successfully.')),
        catchError((err) => {
          this.errorSubject.next(err.error?.message ?? err.message);
          return throwError(() => err);
        }),
        finalize(() => this.loadingSubject.next(false))
      );
  }

  // ── Cleanup ───────────────────────────────────────────────────────────

  clearGradebook(): void {
    this.gradebookSubject.next(null);
  }

  clearError(): void {
    this.errorSubject.next(null);
  }

  clearSuccess(): void {
    this.successSubject.next(null);
  }
}
