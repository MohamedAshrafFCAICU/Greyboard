import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from 'environments/environment';
import {
  AggregatedCalendarEventData,
  CreatePersonalCalendarEventRequest,
  CreatePersonalCalendarEventResponse,
  DeletePersonalCalendarEventResponse,
  GetAggregatedCalendarResponse,
  GetPersonalCalendarEventsParams,
  UpdatePersonalCalendarEventRequest,
  UpdatePersonalCalendarEventResponse,
  UserCalendarEventData
} from '../models/personal-calendar.model';

@Injectable({
  providedIn: 'root'
})
export class PersonalCalendarApiService {

  private readonly baseUrl = `${environment.apiUrl}/calendar`;
  private readonly http = inject(HttpClient);

  getAggregatedCalendar(
    params?: GetPersonalCalendarEventsParams
  ): Observable<GetAggregatedCalendarResponse> {
    let httpParams = new HttpParams();
    if (params?.year != null) httpParams = httpParams.set('year', params.year);
    if (params?.month != null) httpParams = httpParams.set('month', params.month);

    return this.http.get<GetAggregatedCalendarResponse>(
      this.baseUrl,
      { params: httpParams }
    );
  }

  createPersonalCalendarEvent(
    request: CreatePersonalCalendarEventRequest
  ): Observable<CreatePersonalCalendarEventResponse> {
    return this.http.post<CreatePersonalCalendarEventResponse>(
      `${this.baseUrl}/events`,
      request
    );
  }

  updatePersonalCalendarEvent(
    eventId: string,
    request: UpdatePersonalCalendarEventRequest
  ): Observable<UpdatePersonalCalendarEventResponse> {
    return this.http.put<UpdatePersonalCalendarEventResponse>(
      `${this.baseUrl}/events/${eventId}`,
      request
    );
  }

  deletePersonalCalendarEvent(
    eventId: string,
    deleteAll = false
  ): Observable<DeletePersonalCalendarEventResponse> {
    const params = new HttpParams().set('deleteAll', deleteAll);
    return this.http.delete<DeletePersonalCalendarEventResponse>(
      `${this.baseUrl}/events/${eventId}`,
      { params }
    );
  }

}