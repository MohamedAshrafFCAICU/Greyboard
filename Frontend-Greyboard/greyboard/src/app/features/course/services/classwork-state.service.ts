import { Injectable, inject } from '@angular/core';
import { Router } from '@angular/router';
import { BehaviorSubject, Observable, map, finalize } from 'rxjs';
import { ClassworkApiService } from '../api/classwork-api.service';
import {
  CreateOrUpdateQuizRequest, GetAllQuizzesResponse, GetQuizByIdResponse,
  GetAllAssignmentsResponse, GetAssignmentByIdResponse, AssignmentDetail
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

  // ── Assignment state ───────────────────────────────────────────────────

  private assignmentsSubject = new BehaviorSubject<GetAllAssignmentsResponse | null>(null);
  assignments$ = this.assignmentsSubject.asObservable();

  private selectedAssignmentSubject = new BehaviorSubject<GetAssignmentByIdResponse | null>(null);
  selectedAssignment$ = this.selectedAssignmentSubject.asObservable();

  private assignmentLoadingSubject = new BehaviorSubject<boolean>(false);
  assignmentLoading$ = this.assignmentLoadingSubject.asObservable();

  private assignmentErrorSubject = new BehaviorSubject<string | null>(null);
  assignmentError$ = this.assignmentErrorSubject.asObservable();

  loadAssignments(courseId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getAllAssignments(courseId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.assignmentsSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  loadAssignmentById(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getAssignmentById(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.selectedAssignmentSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  createAssignment(courseId: string, data: Parameters<ClassworkApiService['createAssignment']>[1]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.createAssignment(courseId, data)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  updateAssignment(courseId: string, assignmentId: string, data: Parameters<ClassworkApiService['updateAssignment']>[2]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.updateAssignment(courseId, assignmentId, data)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  deleteAssignment(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.deleteAssignment(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  submitAssignment(courseId: string, assignmentId: string, files: File[]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.submitAssignment(courseId, assignmentId, files)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  deleteSubmission(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.deleteSubmission(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  downloadAssignmentAttachment(courseId: string, assignmentId: string, attachmentId: string, fileName: string): void {
    this.classworkApi.downloadAssignmentAttachment(courseId, assignmentId, attachmentId)
      .subscribe({
        next: (blob) => {
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = fileName;
          a.click();
          URL.revokeObjectURL(url);
        },
        error: (err) => this.assignmentErrorSubject.next(err.error?.message ?? err.message)
      });
  }

  clearSelectedAssignment(): void {
    this.selectedAssignmentSubject.next(null);
  }

  clearAssignmentError(): void {
    this.assignmentErrorSubject.next(null);
  }
}
