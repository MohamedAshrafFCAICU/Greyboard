import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../../../environments/environment';
import { inject } from '@angular/core';
import {
  CreateOrUpdateQuizRequest, CreateUpdateOrDeleteQuizResponse,
  GetAllQuizzesResponse, GetQuizByIdResponse
} from '../models/classwork.model';
import { Observable } from 'rxjs';

@Injectable({
  providedIn: 'root'
})
export class ClassworkApiService {

  private baseUrl = `${environment.apiUrl}/courses`;
  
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

}
