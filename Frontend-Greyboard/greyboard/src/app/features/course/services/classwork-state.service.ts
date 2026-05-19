import { Injectable, inject } from '@angular/core';
import { Router } from '@angular/router';
import { BehaviorSubject, Observable, map,finalize } from 'rxjs';
import { ClassworkApiService } from '../api/classwork-api.service';
import { CreateOrUpdateQuizRequest, GetAllQuizzesResponse, GetQuizByIdResponse } from '../models/classwork.model';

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
}
