import { Injectable, inject } from '@angular/core';
import { Router } from '@angular/router';
import { BehaviorSubject, Observable, map,finalize } from 'rxjs';
import { ClassworkApiService } from '../api/classwork-api.service';
import {
  CreateOrUpdateQuizRequest, GetAllQuizzesResponse, GetQuizByIdResponse,
  SubmitQuizRequest,
  GetQuizSubmissionsResponse,
  GetQuizSubmissionDetailResponse,
  GetCheatingReportResponse
} from '../models/classwork.model';

@Injectable({
  providedIn: 'root'
})
export class ClassworkStateService {

  private readonly classworkApi = inject(ClassworkApiService);
  private readonly router = inject(Router);

  private quizzesSubject = new BehaviorSubject<GetAllQuizzesResponse | null>(null);
  quizzes$ = this.quizzesSubject.asObservable();
  
  private selectedQuizSubject = new BehaviorSubject<GetQuizByIdResponse | null>(null);
  selectedQuiz$ = this.selectedQuizSubject.asObservable();
  
  private loadingSubject = new BehaviorSubject<boolean>(false);
  loading$ = this.loadingSubject.asObservable();
  
  private errorSubject = new BehaviorSubject<string | null>(null);
  error$ = this.errorSubject.asObservable();

  private submissionsSubject = new BehaviorSubject<GetQuizSubmissionsResponse | null>(null);
  submissions$ = this.submissionsSubject.asObservable();

  private submissionDetailSubject = new BehaviorSubject<GetQuizSubmissionDetailResponse | null>(null);
  submissionDetail$ = this.submissionDetailSubject.asObservable();

  private cheatingReportSubject = new BehaviorSubject<GetCheatingReportResponse | null>(null);
  cheatingReport$ = this.cheatingReportSubject.asObservable();

  private submitSuccessSubject = new BehaviorSubject<boolean | null>(null);
  submitSuccess$ = this.submitSuccessSubject.asObservable();

  loadQuizzes(courseId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getAllQuizzes(courseId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.quizzesSubject.next(res),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  loadQuizById(courseId: string, quizId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getQuizById(courseId, quizId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.selectedQuizSubject.next(res),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  createQuiz(courseId: string, request: CreateOrUpdateQuizRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.createQuiz(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  updateQuiz(courseId: string, request: CreateOrUpdateQuizRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.updateQuiz(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  deleteQuiz(courseId: string, quizId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.deleteQuiz(courseId, quizId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  clearSelectedQuiz(): void {
    this.selectedQuizSubject.next(null);
  }

  clearError(): void {
    this.errorSubject.next(null);
  }

  submitQuiz(courseId: string, quizId: string, request: SubmitQuizRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.submitQuiz(courseId, quizId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => {
          this.submitSuccessSubject.next(true);
        },
        error: (err) => {
          this.errorSubject.next(err?.error?.message ?? err?.message ?? 'Submission failed.');
          this.submitSuccessSubject.next(false);
        }
      });
  }

  loadSubmissions(courseId: string, quizId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getQuizSubmissions(courseId, quizId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.submissionsSubject.next(res),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  loadSubmissionDetail(courseId: string, quizId: string, submissionId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getQuizSubmissionDetail(courseId, quizId, submissionId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.submissionDetailSubject.next(res),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  loadCheatingReport(courseId: string, quizId: string, submissionId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getCheatingDetectionReport(courseId, quizId, submissionId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.cheatingReportSubject.next(res),
        error: (err) => this.errorSubject.next(err.message)
      });
  }

  clearSubmissions(): void {
    this.submissionsSubject.next(null);
  }

  clearSubmissionDetail(): void {
    this.submissionDetailSubject.next(null);
  }

  clearCheatingReport(): void {
    this.cheatingReportSubject.next(null);
  }

}
