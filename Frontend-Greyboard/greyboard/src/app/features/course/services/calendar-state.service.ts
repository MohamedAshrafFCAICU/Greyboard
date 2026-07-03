import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { CalendarApiService } from '../api/calendar-api.service';
import {
  CourseCalendarEventData,
  CreateCourseCalendarEventRequest,
  GetCourseCalendarEventsParams,
  UpdateCourseCalendarEventRequest
} from '../models/calendar.model';


@Injectable({
  providedIn: 'root'
})
export class CalendarStateService {

  private readonly courseCalendarApi = inject(CalendarApiService);

  private eventsSubject = new BehaviorSubject<CourseCalendarEventData[]>([]);
  private selectedEventSubject = new BehaviorSubject<CourseCalendarEventData | null>(null);
  private loadingSubject = new BehaviorSubject<boolean>(false);
  private errorSubject = new BehaviorSubject<string>('');

  private lastParams?: GetCourseCalendarEventsParams;

  events$: Observable<CourseCalendarEventData[]> = this.eventsSubject.asObservable();
  selectedEvent$: Observable<CourseCalendarEventData | null> = this.selectedEventSubject.asObservable();
  loading$: Observable<boolean> = this.loadingSubject.asObservable();
  error$: Observable<string> = this.errorSubject.asObservable();

  loadCourseCalendarEvents(
    courseId: string,
    params?: GetCourseCalendarEventsParams,
    silent = false
  ): void {
    if (!silent) {
      this.lastParams = params;
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    const activeParams = silent ? (params ?? this.lastParams) : params;

    this.courseCalendarApi.getCourseCalendarEvents(courseId, activeParams).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.eventsSubject.next(response.data);
        }
        if (!silent) {
          this.loadingSubject.next(false);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load course calendar events:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load course calendar events');
          this.eventsSubject.next([]);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  loadCourseCalendarEventById(courseId: string, eventId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.courseCalendarApi.getCourseCalendarEventById(courseId, eventId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.selectedEventSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load course calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load course calendar event');
        this.selectedEventSubject.next(null);
        this.loadingSubject.next(false);
      }
    });
  }

  createCourseCalendarEvent(
    courseId: string,
    request: CreateCourseCalendarEventRequest,
    onSuccess?: (data: CourseCalendarEventData[]) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.courseCalendarApi.createCourseCalendarEvent(courseId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const current = this.eventsSubject.value;
          this.eventsSubject.next([...response.data, ...current]);
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to create course calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to create course calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updateCourseCalendarEvent(
    courseId: string,
    eventId: string,
    request: UpdateCourseCalendarEventRequest,
    onSuccess?: (data: CourseCalendarEventData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.courseCalendarApi.updateCourseCalendarEvent(courseId, eventId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Replace the updated event in the list
          const updated = this.eventsSubject.value.map(e =>
            e.id === eventId ? response.data! : e
          );
          this.eventsSubject.next(updated);

          // Clear selected event to force a fresh load on next detail view
          if (this.selectedEventSubject.value?.id === eventId) {
            this.selectedEventSubject.next(null);
          }

          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update course calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to update course calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }
  
  deleteCourseCalendarEvent(
    courseId: string,
    eventId: string,
    deleteAll = false,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    // Capture the recurrenceGroupId before the delete so we can clean up locally
    const targetEvent = this.eventsSubject.value.find(e => e.id === eventId);
    const recurrenceGroupId = targetEvent?.recurrenceGroupId ?? null;

    this.courseCalendarApi.deleteCourseCalendarEvent(courseId, eventId, deleteAll).subscribe({
      next: (response) => {
        if (response.success) {
          const remaining = deleteAll && recurrenceGroupId
            ? this.eventsSubject.value.filter(e => e.recurrenceGroupId !== recurrenceGroupId)
            : this.eventsSubject.value.filter(e => e.id !== eventId);

          this.eventsSubject.next(remaining);

          // Clear selected event if it was deleted
          if (this.selectedEventSubject.value?.id === eventId) {
            this.selectedEventSubject.next(null);
          }

          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete course calendar event:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to delete course calendar event');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

}