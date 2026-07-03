import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../../../environments/environment';
import { Observable } from 'rxjs';
import { ApiResponse } from '../models/course.model';
import {
  CreateOrUpdateAssignmentResponse,
  CreateOrUpdateQuizRequest,
  CreateUpdateOrDeleteQuizResponse,
  DeleteAssignmentResponse,
  DeleteSubmissionResponse,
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
  SubmitQuizResponse,
  UpdatePlagiarismStatusResponse
} from '../models/classwork.model';

@Injectable({
  providedIn: 'root'
})
export class ClassworkApiService {

  private baseUrl = `${environment.apiUrl}/courses`;
  private assignmentBaseUrl = `${environment.apiUrl}/course`;

  private readonly http = inject(HttpClient);

  createQuiz(courseId: string, request: CreateOrUpdateQuizRequest): Observable<CreateUpdateOrDeleteQuizResponse> {
    const formData = new FormData();
    const boolVal = (b: boolean) => b ? 'true' : 'false';

    formData.append('Title', request.Title);
    formData.append('Description', request.Description);
    formData.append('StartDateTime', request.StartDateTime);
    formData.append('DurationMinutes', String(request.DurationMinutes));
    formData.append('TotalPoints', String(request.TotalPoints));
    formData.append('QuizType', String(request.QuizType));
    formData.append('RandomizeQuestions', boolVal(request.RandomizeQuestions));
    formData.append('ShowCorrectAnswers', boolVal(request.ShowCorrectAnswers));
    formData.append('EnableAutoGradingForWrittenQuestions', boolVal(request.EnableAutoGradingForWrittenQuestions));
    formData.append('EnableCheatDetection', boolVal(request.EnableCheatDetection));

    request.Questions.forEach((q, i) => {
      formData.append(`Questions[${i}].OrderIndex`, String(q.OrderIndex));
      formData.append(`Questions[${i}].QuestionType`, String(q.QuestionType));
      formData.append(`Questions[${i}].Points`, String(q.Points));
      formData.append(`Questions[${i}].QuestionText`, q.QuestionText);
      if (q.CorrectOptionIndex !== undefined)
        formData.append(`Questions[${i}].CorrectOptionIndex`, String(q.CorrectOptionIndex));
      if (q.CorrectAnswer)
        formData.append(`Questions[${i}].CorrectAnswer`, q.CorrectAnswer);
      q.Options?.forEach((o, j) => {
        formData.append(`Questions[${i}].Options[${j}].OrderIndex`, String(o.OrderIndex));
        formData.append(`Questions[${i}].Options[${j}].OptionText`, o.OptionText);
        formData.append(`Questions[${i}].Options[${j}].IsCorrect`, boolVal(o.IsCorrect));
      });
    });

    request.Attachments?.forEach((file, orderIndex) => {
      formData.append(String(orderIndex), file);
    });

    return this.http.post<CreateUpdateOrDeleteQuizResponse>(`${this.baseUrl}/${courseId}/quizzes`, formData);
  }

  updateQuiz(courseId: string, request: CreateOrUpdateQuizRequest): Observable<CreateUpdateOrDeleteQuizResponse> {
    const formData = new FormData();
    const boolVal = (b: boolean) => b ? 'true' : 'false';

    formData.append('QuizId', request.QuizId!);
    formData.append('Title', request.Title);
    formData.append('Description', request.Description);
    formData.append('StartDateTime', request.StartDateTime);
    formData.append('DurationMinutes', String(request.DurationMinutes));
    formData.append('TotalPoints', String(request.TotalPoints));
    formData.append('QuizType', String(request.QuizType));
    formData.append('RandomizeQuestions', boolVal(request.RandomizeQuestions));
    formData.append('ShowCorrectAnswers', boolVal(request.ShowCorrectAnswers));
    formData.append('EnableAutoGradingForWrittenQuestions', boolVal(request.EnableAutoGradingForWrittenQuestions));
    formData.append('EnableCheatDetection', boolVal(request.EnableCheatDetection));

    request.Questions.forEach((q, i) => {
      formData.append(`Questions[${i}].OrderIndex`, String(q.OrderIndex));
      formData.append(`Questions[${i}].QuestionType`, String(q.QuestionType));
      formData.append(`Questions[${i}].Points`, String(q.Points));
      formData.append(`Questions[${i}].QuestionText`, q.QuestionText);
      if (q.CorrectOptionIndex !== undefined)
        formData.append(`Questions[${i}].CorrectOptionIndex`, String(q.CorrectOptionIndex));
      if (q.CorrectAnswer)
        formData.append(`Questions[${i}].CorrectAnswer`, q.CorrectAnswer);
      q.Options?.forEach((o, j) => {
        formData.append(`Questions[${i}].Options[${j}].OrderIndex`, String(o.OrderIndex));
        formData.append(`Questions[${i}].Options[${j}].OptionText`, o.OptionText);
        formData.append(`Questions[${i}].Options[${j}].IsCorrect`, boolVal(o.IsCorrect));
      });
    });

    request.Attachments?.forEach((file, orderIndex) => {
      formData.append(String(orderIndex), file);
    });

    return this.http.put<CreateUpdateOrDeleteQuizResponse>(`${this.baseUrl}/${courseId}/quizzes`, formData);
  }

  deleteQuiz(courseId: string, quizId: string): Observable<CreateUpdateOrDeleteQuizResponse> {
    return this.http.delete<CreateUpdateOrDeleteQuizResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}`);
  }

  getAllQuizzes(courseId: string): Observable<GetAllQuizzesResponse> {
    return this.http.get<GetAllQuizzesResponse>(`${this.baseUrl}/${courseId}/quizzes`);
  }

  getQuizById(courseId: string, quizId: string): Observable<GetQuizByIdResponse> {
    return this.http.get<GetQuizByIdResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}`);
  }

  // ── Assignment endpoints ───────────────────────────────────────────────

  createAssignment(courseId: string, data: {
    title: string; instructions?: string; dueDate: string; maxPoints: number;
    allowLateSubmission: boolean; latePenaltyDurationDays?: number; latePenaltyPercentagePerDay?: number;
    checkPlagiarism: boolean; plagiarismRiskThreshold?: number; isAutoGraded: boolean; attachments?: File[];
  }): Observable<CreateOrUpdateAssignmentResponse> {
    const fd = new FormData();
    const boolVal = (b: boolean) => b ? 'true' : 'false';
    fd.append('Title', data.title);
    if (data.instructions) fd.append('Instructions', data.instructions);
    fd.append('DueDate', data.dueDate);
    fd.append('MaxPoints', String(data.maxPoints));
    fd.append('AllowLateSubmission', boolVal(data.allowLateSubmission));
    if (data.allowLateSubmission) {
      fd.append('LatePenaltyDurationDays', String(data.latePenaltyDurationDays ?? 0));
      fd.append('LatePenaltyPercentagePerDay', String(data.latePenaltyPercentagePerDay ?? 0));
    }
    fd.append('CheckPlagiarism', boolVal(data.checkPlagiarism));
    if (data.checkPlagiarism) {
      fd.append('PlagiarismRiskThreshold', String(data.plagiarismRiskThreshold ?? 0));
    }
    fd.append('IsAutoGraded', boolVal(data.isAutoGraded));
    data.attachments?.forEach(f => fd.append('attachments', f));
    return this.http.post<CreateOrUpdateAssignmentResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments`, fd);
  }

  updateAssignment(courseId: string, assignmentId: string, data: {
    title: string; instructions?: string; dueDate: string; maxPoints: number;
    allowLateSubmission: boolean; latePenaltyDurationDays?: number; latePenaltyPercentagePerDay?: number;
    checkPlagiarism: boolean; plagiarismRiskThreshold?: number; isAutoGraded: boolean;
    newAttachments?: File[]; removeAttachmentIds?: string[];
  }): Observable<CreateOrUpdateAssignmentResponse> {
    const fd = new FormData();
    const boolVal = (b: boolean) => b ? 'true' : 'false';
    fd.append('Title', data.title);
    if (data.instructions) fd.append('Instructions', data.instructions);
    fd.append('DueDate', data.dueDate);
    fd.append('MaxPoints', String(data.maxPoints));
    fd.append('AllowLateSubmission', boolVal(data.allowLateSubmission));
    if (data.allowLateSubmission) {
      fd.append('LatePenaltyDurationDays', String(data.latePenaltyDurationDays ?? 0));
      fd.append('LatePenaltyPercentagePerDay', String(data.latePenaltyPercentagePerDay ?? 0));
    }
    fd.append('CheckPlagiarism', boolVal(data.checkPlagiarism));
    if (data.checkPlagiarism) {
      fd.append('PlagiarismRiskThreshold', String(data.plagiarismRiskThreshold ?? 0));
    }
    fd.append('IsAutoGraded', boolVal(data.isAutoGraded));
    data.newAttachments?.forEach(f => fd.append('newAttachments', f));
    data.removeAttachmentIds?.forEach(id => fd.append('RemoveAttachmentIds', id));
    return this.http.put<CreateOrUpdateAssignmentResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}`, fd);
  }

  deleteAssignment(courseId: string, assignmentId: string): Observable<DeleteAssignmentResponse> {
    return this.http.delete<DeleteAssignmentResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}`);
  }

  getAllAssignments(courseId: string): Observable<GetAllAssignmentsResponse> {
    return this.http.get<GetAllAssignmentsResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments`);
  }

  getAssignmentById(courseId: string, assignmentId: string): Observable<GetAssignmentByIdResponse> {
    return this.http.get<GetAssignmentByIdResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}`);
  }

  downloadAssignmentAttachment(courseId: string, assignmentId: string, attachmentId: string): Observable<Blob> {
    return this.http.get(
      `${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/attachments/${attachmentId}/download`,
      { responseType: 'blob' }
    );
  }

  submitAssignment(courseId: string, assignmentId: string, files: File[]): Observable<SubmitAssignmentResponse> {
    const fd = new FormData();
    files.forEach(f => fd.append('files', f));
    return this.http.post<SubmitAssignmentResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions`, fd);
  }

  deleteSubmission(courseId: string, assignmentId: string): Observable<DeleteSubmissionResponse> {
    return this.http.delete<DeleteSubmissionResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions`);
  }

  getAssignmentSubmissions(courseId: string, assignmentId: string): Observable<GetAssignmentSubmissionsResponse> {
    return this.http.get<GetAssignmentSubmissionsResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions`);
  }

  getMySubmission(courseId: string, assignmentId: string): Observable<GetMySubmissionResponse> {
    return this.http.get<GetMySubmissionResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions/me`);
  }

  getSubmissionDetail(courseId: string, assignmentId: string, submissionId: string): Observable<GetInstructorSubmissionDetailResponse> {
    return this.http.get<GetInstructorSubmissionDetailResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions/${submissionId}`);
  }

  downloadSubmissionAttachment(courseId: string, assignmentId: string, submissionId: string, attachmentId: string): Observable<Blob> {
    return this.http.get(
      `${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions/${submissionId}/attachments/${attachmentId}/download`,
      { responseType: 'blob' }
    );
  }

  getPlagiarismReport(courseId: string, assignmentId: string, submissionId: string): Observable<GetPlagiarismReportResponse> {
    return this.http.get<GetPlagiarismReportResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions/${submissionId}/plagiarism-report`);
  }

  updatePlagiarismStatus(courseId: string, assignmentId: string, submissionId: string, isCheated: boolean): Observable<UpdatePlagiarismStatusResponse> {
    return this.http.put<UpdatePlagiarismStatusResponse>(`${this.assignmentBaseUrl}/${courseId}/assignments/${assignmentId}/submissions/${submissionId}/plagiarism-status`, { isCheated });
  }

  submitQuiz(courseId: string, quizId: string, request: SubmitQuizRequest): Observable<SubmitQuizResponse> {
    const formData = new FormData();

    request.Answers.forEach((a, i) => {
      formData.append(`request.Answers[${i}].QuizQuestionId`, a.QuizQuestionId);
      if (a.ChosenOptionIndex !== undefined)
        formData.append(`request.Answers[${i}].ChosenOptionIndex`, String(a.ChosenOptionIndex));
      if (a.TextAnswer)
        formData.append(`request.Answers[${i}].TextAnswer`, a.TextAnswer);
    });

    if (request.Video) {
      formData.append('video', request.Video);
    }

    return this.http.post<SubmitQuizResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}/submit`, formData);
  }

  getQuizSubmissions(courseId: string, quizId: string): Observable<GetQuizSubmissionsResponse> {
    return this.http.get<GetQuizSubmissionsResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}/submissions`);
  }

  getQuizSubmissionDetail(courseId: string, quizId: string, submissionId: string): Observable<GetQuizSubmissionDetailResponse> {
    return this.http.get<GetQuizSubmissionDetailResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}/submissions/${submissionId}`);
  }

  getCheatingDetectionReport(courseId: string,quizId: string,submissionId: string): Observable<GetCheatingReportResponse> {
    return this.http.get<GetCheatingReportResponse>(`${this.baseUrl}/${courseId}/quizzes/${quizId}/submissions/${submissionId}/report`);
  }

  getViolationCaptures(courseId: string, quizId: string, submissionId: string): Observable<ApiResponse<string[]>> {
    return this.http.get<ApiResponse<string[]>>(`${this.baseUrl}/${courseId}/quizzes/${quizId}/violation-captures`, {
      params: { submissionId }
    });
  }

  downloadViolationCapture(courseId: string, quizId: string, fileName: string): Observable<Blob> {
    return this.http.get(
      `${this.baseUrl}/${courseId}/quizzes/${quizId}/violation-captures/${fileName}`,
      { responseType: 'blob' }
    );
  }
}
