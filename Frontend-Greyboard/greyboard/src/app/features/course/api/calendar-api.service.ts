import { Injectable } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { inject } from '@angular/core';
import { Observable } from 'rxjs';
import { environment } from 'environments/environment';
import {
  CreateCourseCalendarEventRequest,
  CreateCourseCalendarEventResponse,
  DeleteCourseCalendarEventResponse,
  GetCourseCalendarEventByIdResponse,
  GetCourseCalendarEventsParams,
  GetCourseCalendarEventsResponse,
  UpdateCourseCalendarEventRequest,
  UpdateCourseCalendarEventResponse
} from '../models/calendar.model';

@Injectable({
  providedIn: 'root'
})
export class CalendarApiService {

  private readonly baseUrl = `${environment.apiUrl}/course`;
  private readonly http = inject(HttpClient);

  getCourseCalendarEvents(
    courseId: string,
    params?: GetCourseCalendarEventsParams
  ): Observable<GetCourseCalendarEventsResponse> {
    let httpParams = new HttpParams();
    if (params?.year != null) httpParams = httpParams.set('year', params.year);
    if (params?.month != null) httpParams = httpParams.set('month', params.month);

    return this.http.get<GetCourseCalendarEventsResponse>(
      `${this.baseUrl}/${courseId}/calendar`,
      { params: httpParams }
    );
  }

  getCourseCalendarEventById(
    courseId: string,
    eventId: string
  ): Observable<GetCourseCalendarEventByIdResponse> {
    return this.http.get<GetCourseCalendarEventByIdResponse>(
      `${this.baseUrl}/${courseId}/calendar/${eventId}`
    );
  }

  createCourseCalendarEvent(
    courseId: string,
    request: CreateCourseCalendarEventRequest
  ): Observable<CreateCourseCalendarEventResponse> {
    return this.http.post<CreateCourseCalendarEventResponse>(
      `${this.baseUrl}/${courseId}/calendar`,
      request
    );
  }

  updateCourseCalendarEvent(
    courseId: string,
    eventId: string,
    request: UpdateCourseCalendarEventRequest
  ): Observable<UpdateCourseCalendarEventResponse> {
    return this.http.put<UpdateCourseCalendarEventResponse>(
      `${this.baseUrl}/${courseId}/calendar/${eventId}`,
      request
    );
  }

  deleteCourseCalendarEvent(
    courseId: string,
    eventId: string,
    deleteAll = false
  ): Observable<DeleteCourseCalendarEventResponse> {
    const params = new HttpParams().set('deleteAll', deleteAll);
    return this.http.delete<DeleteCourseCalendarEventResponse>(
      `${this.baseUrl}/${courseId}/calendar/${eventId}`,
      { params }
    );
  }

}