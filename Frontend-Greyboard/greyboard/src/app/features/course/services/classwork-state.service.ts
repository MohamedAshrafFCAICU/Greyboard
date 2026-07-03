import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable, finalize } from 'rxjs';
import { ClassworkApiService } from '../api/classwork-api.service';
import { extractApiError } from '../../../shared/utils/api-error.util';
import {
  AssignmentDetail,
  CreateOrUpdateQuizRequest,
  DeleteAssignmentResponse,
  GetAllAssignmentsResponse,
  GetAllQuizzesResponse,
  GetAssignmentByIdResponse,
  GetAssignmentSubmissionsResponse,
  GetCheatingReportResponse,
  GetInstructorSubmissionDetailResponse,
  GetMySubmissionResponse,
  GetPlagiarismReportResponse,
  GetQuizByIdResponse,
  GetQuizSubmissionDetailResponse,
  GetQuizSubmissionsResponse,
  SubmitAssignmentResponse,
  SubmitQuizRequest,
  SubmitQuizResponse
} from '../models/classwork.model';

@Injectable({
  providedIn: 'root'
})
export class ClassworkStateService {

  private readonly classworkApi = inject(ClassworkApiService);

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

  loadQuizzes(courseId: string, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next(null);
    this.classworkApi.getAllQuizzes(courseId)
      .pipe(finalize(() => {
        if (!silent) this.loadingSubject.next(false);
      }))
      .subscribe({
        next: (res) => this.quizzesSubject.next(res),
        error: (err) => {
          if (!silent) this.errorSubject.next(extractApiError(err));
        }
      });
  }

  loadQuizById(courseId: string, quizId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getQuizById(courseId, quizId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.selectedQuizSubject.next(res),
        error: (err) => this.errorSubject.next(extractApiError(err))
      });
  }

  createQuiz(courseId: string, request: CreateOrUpdateQuizRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.createQuiz(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(extractApiError(err))
      });
  }

  updateQuiz(courseId: string, request: CreateOrUpdateQuizRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.updateQuiz(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(extractApiError(err))
      });
  }

  deleteQuiz(courseId: string, quizId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.deleteQuiz(courseId, quizId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadQuizzes(courseId),
        error: (err) => this.errorSubject.next(extractApiError(err))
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
          this.errorSubject.next(extractApiError(err));
          this.submitSuccessSubject.next(false);
        }
      });
  }

  loadSubmissions(courseId: string, quizId: string, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next(null);
    this.classworkApi.getQuizSubmissions(courseId, quizId)
      .pipe(finalize(() => {
        if (!silent) this.loadingSubject.next(false);
      }))
      .subscribe({
        next: (res) => this.submissionsSubject.next(res),
        error: (err) => {
          if (!silent) this.errorSubject.next(extractApiError(err));
        }
      });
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

  loadAssignments(courseId: string, silent = false): void {
    if (!silent) {
      this.assignmentLoadingSubject.next(true);
    }
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getAllAssignments(courseId)
      .pipe(finalize(() => {
        if (!silent) this.assignmentLoadingSubject.next(false);
      }))
      .subscribe({
        next: (res) => this.assignmentsSubject.next(res),
        error: (err) => {
          if (!silent) this.assignmentErrorSubject.next(extractApiError(err));
        }
      });
  }

  loadAssignmentById(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getAssignmentById(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.selectedAssignmentSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  createAssignment(courseId: string, data: Parameters<ClassworkApiService['createAssignment']>[1]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.createAssignment(courseId, data)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  updateAssignment(courseId: string, assignmentId: string, data: Parameters<ClassworkApiService['updateAssignment']>[2]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.updateAssignment(courseId, assignmentId, data)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  deleteAssignment(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.deleteAssignment(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  submitAssignment(courseId: string, assignmentId: string, files: File[]): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.submitAssignment(courseId, assignmentId, files)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  deleteSubmission(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.deleteSubmission(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAssignments(courseId),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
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
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  viewAssignmentAttachment(courseId: string, assignmentId: string, attachmentId: string, fileName: string): void {
    this.classworkApi.downloadAssignmentAttachment(courseId, assignmentId, attachmentId)
      .subscribe({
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
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  clearSelectedAssignment(): void {
    this.selectedAssignmentSubject.next(null);
  }

  clearAssignmentError(): void {
    this.assignmentErrorSubject.next(null);
  }

  // ── Assignment submissions state ──────────────────────────────────────

  private assignmentSubmissionsSubject = new BehaviorSubject<GetAssignmentSubmissionsResponse | null>(null);
  assignmentSubmissions$ = this.assignmentSubmissionsSubject.asObservable();

  private assignmentSubmissionDetailSubject = new BehaviorSubject<GetInstructorSubmissionDetailResponse | null>(null);
  assignmentSubmissionDetail$ = this.assignmentSubmissionDetailSubject.asObservable();

  private plagiarismReportSubject = new BehaviorSubject<GetPlagiarismReportResponse | null>(null);
  plagiarismReport$ = this.plagiarismReportSubject.asObservable();

  loadAssignmentSubmissions(courseId: string, assignmentId: string, silent = false): void {
    if (!silent) {
      this.assignmentLoadingSubject.next(true);
    }
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getAssignmentSubmissions(courseId, assignmentId)
      .pipe(finalize(() => {
        if (!silent) {
          this.assignmentLoadingSubject.next(false);
        }
      }))
      .subscribe({
        next: (res) => this.assignmentSubmissionsSubject.next(res),
        error: (err) => {
          if (!silent) {
            this.assignmentErrorSubject.next(extractApiError(err));
          }
        }
      });
  }

  loadAssignmentSubmissionDetail(courseId: string, assignmentId: string, submissionId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getSubmissionDetail(courseId, assignmentId, submissionId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.assignmentSubmissionDetailSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  loadPlagiarismReport(courseId: string, assignmentId: string, submissionId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getPlagiarismReport(courseId, assignmentId, submissionId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.plagiarismReportSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  updatePlagiarismStatus(courseId: string, assignmentId: string, submissionId: string, isCheated: boolean): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.updatePlagiarismStatus(courseId, assignmentId, submissionId, isCheated)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: () => {
          // Reload the plagiarism report to get updated status
          this.loadPlagiarismReport(courseId, assignmentId, submissionId);
          // Reload the submissions list to update the flagged badge
          this.loadAssignmentSubmissions(courseId, assignmentId);
        },
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  downloadSubmissionAttachment(courseId: string, assignmentId: string, submissionId: string, attachmentId: string, fileName: string): void {
    this.classworkApi.downloadSubmissionAttachment(courseId, assignmentId, submissionId, attachmentId)
      .subscribe({
        next: (blob) => {
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = fileName;
          a.click();
          URL.revokeObjectURL(url);
        },
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  viewSubmissionAttachment(courseId: string, assignmentId: string, submissionId: string, attachmentId: string, fileName: string): void {
    this.classworkApi.downloadSubmissionAttachment(courseId, assignmentId, submissionId, attachmentId)
      .subscribe({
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
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  clearAssignmentSubmissions(): void {
    this.assignmentSubmissionsSubject.next(null);
  }

  clearAssignmentSubmissionDetail(): void {
    this.assignmentSubmissionDetailSubject.next(null);
  }

  clearPlagiarismReport(): void {
    this.plagiarismReportSubject.next(null);
  }

  // ── Student submission status ─────────────────────────────────────────

  private mySubmissionSubject = new BehaviorSubject<GetMySubmissionResponse | null>(null);
  mySubmission$ = this.mySubmissionSubject.asObservable();

  loadMySubmission(courseId: string, assignmentId: string): void {
    this.assignmentLoadingSubject.next(true);
    this.assignmentErrorSubject.next(null);
    this.classworkApi.getMySubmission(courseId, assignmentId)
      .pipe(finalize(() => this.assignmentLoadingSubject.next(false)))
      .subscribe({
        next: (res) => this.mySubmissionSubject.next(res),
        error: (err) => this.assignmentErrorSubject.next(extractApiError(err))
      });
  }

  clearMySubmission(): void {
    this.mySubmissionSubject.next(null);
  }

  loadSubmissionDetail(courseId: string, quizId: string, submissionId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getQuizSubmissionDetail(courseId, quizId, submissionId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.submissionDetailSubject.next(res),
        error: (err) => this.errorSubject.next(extractApiError(err))
      });
  }

  updateLocalQuestionScore(questionId: string, score: number): void {
    const current = this.submissionDetailSubject.value;
    if (current?.data) {
      const updatedQuestions = current.data.questions.map(q => 
        q.questionId === questionId ? { ...q, score } : q
      );
      const newTotal = updatedQuestions.reduce((sum, q) => sum + (q.score || 0), 0);
      this.submissionDetailSubject.next({
        ...current,
        data: {
          ...current.data,
          questions: updatedQuestions,
          totalScore: newTotal
        }
      });
    }
  }

  updateLocalOverallScore(totalScore: number): void {
    const current = this.submissionDetailSubject.value;
    if (current?.data) {
      this.submissionDetailSubject.next({
        ...current,
        data: {
          ...current.data,
          totalScore
        }
      });
    }
  }

  loadCheatingReport(courseId: string, quizId: string, submissionId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.classworkApi.getCheatingDetectionReport(courseId, quizId, submissionId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.cheatingReportSubject.next(res),
        error: (err) => this.errorSubject.next(extractApiError(err))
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
