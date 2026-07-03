import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { PersonalCalendarApiService } from '../api/personal-calendar-api.service';
import {
  AggregatedCalendarEventData,
  CreatePersonalCalendarEventRequest,
  GetPersonalCalendarEventsParams,
  UpdatePersonalCalendarEventRequest,
  UserCalendarEventData
} from '../models/personal-calendar.model';

@Injectable({
  providedIn: 'root'
})
export class PersonalCalendarStateService {

  private readonly personalCalendarApi = inject(PersonalCalendarApiService);

  /**
   * Holds the aggregated dashboard view (personal + all enrolled course events),
   * sorted chronologically by startDateTime as returned by the backend.
   */
  private aggregatedEventsSubject = new BehaviorSubject<AggregatedCalendarEventData[]>([]);
  private loadingSubject = new BehaviorSubject<boolean>(false);
  private errorSubject = new BehaviorSubject<string>('');

  private lastParams?: GetPersonalCalendarEventsParams;

  aggregatedEvents$: Observable<AggregatedCalendarEventData[]> = this.aggregatedEventsSubject.asObservable();
  loading$: Observable<boolean> = this.loadingSubject.asObservable();
  error$: Observable<string> = this.errorSubject.asObservable();

  loadAggregatedCalendar(params?: GetPersonalCalendarEventsParams, silent = false): void {
    if (!silent) {
      this.lastParams = params;
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    const activeParams = silent ? (params ?? this.lastParams) : params;

    this.personalCalendarApi.getAggregatedCalendar(activeParams).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.aggregatedEventsSubject.next(response.data);
        }
        if (!silent) {
          this.loadingSubject.next(false);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load aggregated calendar:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load calendar');
          this.aggregatedEventsSubject.next([]);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  createPersonalCalendarEvent(
    request: CreatePersonalCalendarEventRequest,
    onSuccess?: (data: UserCalendarEventData[]) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.personalCalendarApi.createPersonalCalendarEvent(request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Map new occurrences to AggregatedCalendarEventData shape and merge
          const newEntries: AggregatedCalendarEventData[] = response.data.map(e => ({
            id: e.id,
            title: e.title,
            description: e.description,
            startDateTime: e.startDateTime,
            endDateTime: e.endDateTime,
            color: e.color,
            eventSource: 'personal',
            courseId: null,
            courseName: null,
            eventType: null,
            isRecurring: e.isRecurring,
            recurrenceGroupId: e.recurrenceGroupId,
          }));

          const merged = [...this.aggregatedEventsSubject.value, ...newEntries]
            .sort((a, b) => a.startDateTime.localeCompare(b.startDateTime));

          this.aggregatedEventsSubject.next(merged);
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to create personal calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to create personal calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updatePersonalCalendarEvent(
    eventId: string,
    request: UpdatePersonalCalendarEventRequest,
    onSuccess?: (data: UserCalendarEventData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.personalCalendarApi.updatePersonalCalendarEvent(eventId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const updated = this.aggregatedEventsSubject.value.map(e => {
            if (e.id !== eventId) return e;
            // Patch only the fields that a personal event owns
            return {
              ...e,
              title: response.data!.title,
              description: response.data!.description,
              startDateTime: response.data!.startDateTime,
              endDateTime: response.data!.endDateTime,
              color: response.data!.color,
              isRecurring: response.data!.isRecurring,
              recurrenceGroupId: response.data!.recurrenceGroupId,
            };
          }).sort((a, b) => a.startDateTime.localeCompare(b.startDateTime));

          this.aggregatedEventsSubject.next(updated);
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update personal calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to update personal calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deletePersonalCalendarEvent(
    eventId: string,
    deleteAll = false,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    const targetEvent = this.aggregatedEventsSubject.value.find(e => e.id === eventId);
    const recurrenceGroupId = targetEvent?.recurrenceGroupId ?? null;

    this.personalCalendarApi.deletePersonalCalendarEvent(eventId, deleteAll).subscribe({
      next: (response) => {
        if (response.success) {
          const remaining = deleteAll && recurrenceGroupId
            ? this.aggregatedEventsSubject.value.filter(
              e => !(e.eventSource === 'personal' && e.recurrenceGroupId === recurrenceGroupId)
            )
            : this.aggregatedEventsSubject.value.filter(e => e.id !== eventId);

          this.aggregatedEventsSubject.next(remaining);
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete personal calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to delete personal calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

}