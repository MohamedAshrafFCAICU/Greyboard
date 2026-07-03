import { Component, OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';

import { CalendarStateService } from '../../services/calendar-state.service';
import { CourseStateService } from '../../services/course-state.service';
import {
  CourseCalendarEventData,
  EventType,
  CreateCourseCalendarEventRequest,
  UpdateCourseCalendarEventRequest
} from '../../models/calendar.model';
import { UserRole } from '../../models/course.model';

@Component({
  selector: 'app-calendar',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './calendar.component.html',
  styleUrl: './calendar.component.css'
})
export class CalendarComponent implements OnInit, OnDestroy {
  private readonly route         = inject(ActivatedRoute);
  private readonly calendarState = inject(CalendarStateService);
  private readonly courseState   = inject(CourseStateService);
  private readonly fb            = inject(FormBuilder);
  private readonly cdr           = inject(ChangeDetectorRef);
  private readonly destroy$      = new Subject<void>();

  readonly events$  = this.calendarState.events$;
  readonly loading$ = this.calendarState.loading$;
  readonly error$   = this.calendarState.error$;

  courseId = '';
  userRole = signal<UserRole | null>(null);

  // ── Calendar state ────────────────────────────────────────────
  currentYear  = signal(new Date().getFullYear());
  currentMonth = signal(new Date().getMonth() + 1); // 1-based
  selectedDate = signal<Date | null>(new Date());

  // Computed calendar grid
  calendarWeeks = signal<(Date | null)[][]>([]);

  // Events grouped by date string (YYYY-MM-DD)
  eventsByDate = signal<Map<string, CourseCalendarEventData[]>>(new Map());

  // Events for selected day panel
  selectedDayEvents = signal<CourseCalendarEventData[]>([]);

  // ── Create / Edit modal ───────────────────────────────────────
  showFormModal  = signal(false);
  isEditMode     = signal(false);
  editingEvent   = signal<CourseCalendarEventData | null>(null);
  formSubmitting = signal(false);
  formError      = signal('');
  eventForm!: FormGroup;

  // ── Delete modal ──────────────────────────────────────────────
  showDeleteModal   = signal(false);
  deletingEvent     = signal<CourseCalendarEventData | null>(null);
  deleteSubmitting  = signal(false);
  deleteError       = signal('');
  deleteAllRecurring = signal(false);

  // ── Recurring update modal ────────────────────────────────────
  showRecurringModal   = signal(false);
  recurringUpdateEvent = signal<CourseCalendarEventData | null>(null);
  updateAllInGroup     = signal(false);

  readonly eventTypeOptions: { label: string; value: EventType }[] = [
    { label: 'Lecture',    value: EventType.Lecture    },
    { label: 'Lab',        value: EventType.Lab        },
    { label: 'Exam',       value: EventType.Exam       },
    { label: 'Meeting',    value: EventType.Meeting    },
    { label: 'Assignment', value: EventType.Assignment },
    { label: 'Quiz',       value: EventType.Quiz       },
    { label: 'Other',      value: EventType.Other      },
  ];

  readonly weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  get isCreatorOrInstructor(): boolean {
    const r = this.userRole();
    return r === 'Creator' || r === 'Instructor';
  }

  get isRecurringValue(): boolean {
    return !!this.eventForm?.get('isRecurring')?.value;
  }

  get monthLabel(): string {
    return new Date(this.currentYear(), this.currentMonth() - 1, 1)
      .toLocaleDateString('en-US', { month: 'long', year: 'numeric' });
  }

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.buildForm();
    this.loadCurrentMonth();

    this.events$
      .pipe(takeUntil(this.destroy$))
      .subscribe(events => {
        this.rebuildEventMap(events);
        this.refreshSelectedDay();
      });
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  // ── Data loading ──────────────────────────────────────────────

  private loadCurrentMonth(): void {
    this.calendarState.loadCourseCalendarEvents(this.courseId, {
      year:  this.currentYear(),
      month: this.currentMonth(),
    });
    this.buildCalendarGrid();
  }

  private rebuildEventMap(events: CourseCalendarEventData[]): void {
    const map = new Map<string, CourseCalendarEventData[]>();
    for (const ev of events) {
      const key = this.toDateKey(new Date(ev.startDateTime));
      const existing = map.get(key) ?? [];
      existing.push(ev);
      map.set(key, existing);
    }
    this.eventsByDate.set(map);
  }

  private refreshSelectedDay(): void {
    const d = this.selectedDate();
    if (!d) return;
    const key = this.toDateKey(d);
    this.selectedDayEvents.set(this.eventsByDate().get(key) ?? []);
  }

  // ── Calendar grid ─────────────────────────────────────────────

  private buildCalendarGrid(): void {
    const year  = this.currentYear();
    const month = this.currentMonth(); // 1-based
    const firstDay = new Date(year, month - 1, 1).getDay(); // 0=Sun
    const daysInMonth = new Date(year, month, 0).getDate();

    const cells: (Date | null)[] = [
      ...Array(firstDay).fill(null),
      ...Array.from({ length: daysInMonth }, (_, i) => new Date(year, month - 1, i + 1)),
    ];

    // pad to full weeks
    while (cells.length % 7 !== 0) cells.push(null);

    const weeks: (Date | null)[][] = [];
    for (let i = 0; i < cells.length; i += 7) {
      weeks.push(cells.slice(i, i + 7));
    }
    this.calendarWeeks.set(weeks);
  }

  // ── Navigation ────────────────────────────────────────────────

  prevMonth(): void {
    let m = this.currentMonth() - 1;
    let y = this.currentYear();
    if (m < 1) { m = 12; y--; }
    this.currentMonth.set(m);
    this.currentYear.set(y);
    this.loadCurrentMonth();
  }

  nextMonth(): void {
    let m = this.currentMonth() + 1;
    let y = this.currentYear();
    if (m > 12) { m = 1; y++; }
    this.currentMonth.set(m);
    this.currentYear.set(y);
    this.loadCurrentMonth();
  }

  goToToday(): void {
    const now = new Date();
    this.currentMonth.set(now.getMonth() + 1);
    this.currentYear.set(now.getFullYear());
    this.selectedDate.set(now);
    this.loadCurrentMonth();
  }

  selectDay(date: Date | null): void {
    if (!date) return;
    this.selectedDate.set(date);
    const key = this.toDateKey(date);
    this.selectedDayEvents.set(this.eventsByDate().get(key) ?? []);
  }

  // ── Helpers ───────────────────────────────────────────────────

  toDateKey(d: Date): string {
    const pad = (n: number) => String(n).padStart(2, '0');
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
  }

  isToday(date: Date | null): boolean {
    if (!date) return false;
    const t = new Date();
    return date.getFullYear() === t.getFullYear()
      && date.getMonth() === t.getMonth()
      && date.getDate() === t.getDate();
  }

  isSelected(date: Date | null): boolean {
    if (!date || !this.selectedDate()) return false;
    return this.toDateKey(date) === this.toDateKey(this.selectedDate()!);
  }

  getEventsForDay(date: Date | null): CourseCalendarEventData[] {
    if (!date) return [];
    return this.eventsByDate().get(this.toDateKey(date)) ?? [];
  }

  getDotsForDay(date: Date | null): CourseCalendarEventData[] {
    return this.getEventsForDay(date).slice(0, 7);
  }

  getOverflowCount(date: Date | null): number {
    return Math.max(0, this.getEventsForDay(date).length - 7);
  }

  formatTime(iso: string): string {
    if (!iso) return '';
    return new Date(iso).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit', hour12: true });
  }

  formatDate(iso: string): string {
    if (!iso) return '';
    return new Date(iso).toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
  }

  durationMinutes(start: string, end: string): number {
    return Math.round((new Date(end).getTime() - new Date(start).getTime()) / 60000);
  }

  selectedDateLabel(): string {
    const d = this.selectedDate();
    if (!d) return '';
    return d.toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' });
  }

  eventTypeBadgeClass(eventType: string): string {
    const map: Record<string, string> = {
      Lecture:    'badge-lecture',
      Lab:        'badge-lab',
      Exam:       'badge-exam',
      Meeting:    'badge-meeting',
      Assignment: 'badge-assignment',
      Quiz:       'badge-quiz',
      Other:      'badge-other',
    };
    return map[eventType] ?? 'badge-other';
  }

  private toDatetimeLocal(iso: string): string {
    if (!iso) return '';
    try {
      const d = new Date(iso);
      const pad = (n: number) => String(n).padStart(2, '0');
      return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
    } catch { return ''; }
  }

  private toIso(datetimeLocal: string): string {
    if (!datetimeLocal) return '';
    const s = datetimeLocal.length === 16 ? `${datetimeLocal}:00` : datetimeLocal;
    return new Date(s).toISOString();
  }

  // ── Form ──────────────────────────────────────────────────────

  private buildForm(): void {
    this.eventForm = this.fb.group({
      title:             ['', [Validators.required, Validators.minLength(2), Validators.maxLength(200)]],
      description:       [''],
      startDateTime:     ['', Validators.required],
      endDateTime:       ['', Validators.required],
      eventType:         [EventType.Lecture, Validators.required],
      isRecurring:       [false],
      recurrenceEndDate: [null],
    });
  }

  get f() { return this.eventForm.controls; }

  // ── Open Create modal ─────────────────────────────────────────

  openCreateModal(): void {
    this.isEditMode.set(false);
    this.editingEvent.set(null);
    this.formError.set('');
    this.formSubmitting.set(false);

    // Pre-fill start/end with selected day at 9:00–10:00 AM
    const base = this.selectedDate() ?? new Date();
    const pad  = (n: number) => String(n).padStart(2, '0');
    const datePart = `${base.getFullYear()}-${pad(base.getMonth() + 1)}-${pad(base.getDate())}`;

    this.eventForm.reset({
      title:             '',
      description:       '',
      startDateTime:     `${datePart}T09:00`,
      endDateTime:       `${datePart}T10:00`,
      eventType:         EventType.Lecture,
      isRecurring:       false,
      recurrenceEndDate: null,
    });
    this.showFormModal.set(true);
  }

  // ── Open Edit modal ───────────────────────────────────────────

  openEditModal(event: CourseCalendarEventData): void {
    this.isEditMode.set(true);
    this.editingEvent.set(event);
    this.formError.set('');
    this.formSubmitting.set(false);

    this.eventForm.patchValue({
      title:         event.title,
      description:   event.description ?? '',
      startDateTime: this.toDatetimeLocal(event.startDateTime),
      endDateTime:   this.toDatetimeLocal(event.endDateTime),
      eventType:     EventType[event.eventType as keyof typeof EventType] ?? EventType.Lecture,
      isRecurring:   false,
      recurrenceEndDate: null,
    });
    this.showFormModal.set(true);
  }

  closeFormModal(): void { this.showFormModal.set(false); }

  submitForm(): void {
    this.eventForm.markAllAsTouched();
    if (this.eventForm.invalid) return;

    const v = this.eventForm.value;

    if (new Date(v.startDateTime) >= new Date(v.endDateTime)) {
      this.formError.set('End date & time must be after the start date & time.');
      return;
    }

    if (!this.isEditMode() && new Date(v.startDateTime) <= new Date()) {
      this.formError.set('Start date & time must be in the future.');
      return;
    }

    if (v.isRecurring && !v.recurrenceEndDate) {
      this.formError.set('Recurrence end date is required for recurring events.');
      return;
    }

    if (v.isRecurring && new Date(v.recurrenceEndDate) <= new Date(v.startDateTime)) {
      this.formError.set('Recurrence end date must be after the start date.');
      return;
    }

    this.formSubmitting.set(true);
    this.formError.set('');

    if (this.isEditMode() && this.editingEvent()) {
      const event = this.editingEvent()!;
      if (event.isRecurring) {
        // Show recurring update choice
        this.recurringUpdateEvent.set(event);
        this.updateAllInGroup.set(false);
        this.showFormModal.set(false);
        this.formSubmitting.set(false);
        this.showRecurringModal.set(true);
      } else {
        this.doUpdate(event.id, false);
      }
    } else {
      const request: CreateCourseCalendarEventRequest = {
        title:             v.title.trim(),
        description:       v.description?.trim() ?? '',
        startDateTime:     this.toIso(v.startDateTime),
        endDateTime:       this.toIso(v.endDateTime),
        eventType:         Number(v.eventType) as EventType,
        isRecurring:       v.isRecurring,
        recurrenceEndDate: v.isRecurring ? this.toIso(v.recurrenceEndDate) : null,
      };
      this.calendarState.createCourseCalendarEvent(
        this.courseId,
        request,
        () => {
          this.formSubmitting.set(false);
          this.closeFormModal();
        },
        (err) => {
          this.formSubmitting.set(false);
          this.formError.set(err?.error?.message || 'Failed to create event.');
        }
      );
    }
  }

  // ── Recurring update choice ───────────────────────────────────

  confirmRecurringUpdate(updateAll: boolean): void {
    const event = this.recurringUpdateEvent();
    if (!event) return;
    this.showRecurringModal.set(false);
    this.showFormModal.set(true);
    this.formSubmitting.set(true);
    this.doUpdate(event.id, updateAll);
  }

  cancelRecurringUpdate(): void {
    this.showRecurringModal.set(false);
    this.recurringUpdateEvent.set(null);
    this.formSubmitting.set(false);
  }

  private doUpdate(eventId: string, updateAllInGroup: boolean): void {
    const v = this.eventForm.value;
    const request: UpdateCourseCalendarEventRequest = {
      title:           v.title.trim(),
      description:     v.description?.trim() ?? '',
      startDateTime:   this.toIso(v.startDateTime),
      endDateTime:     this.toIso(v.endDateTime),
      eventType:       Number(v.eventType) as EventType,
      updateAllInGroup,
    };
    this.calendarState.updateCourseCalendarEvent(
      this.courseId,
      eventId,
      request,
      () => {
        this.formSubmitting.set(false);
        this.closeFormModal();
      },
      (err) => {
        this.formSubmitting.set(false);
        this.formError.set(err?.error?.message || 'Failed to update event.');
      }
    );
  }

  // ── Delete ────────────────────────────────────────────────────

  openDeleteModal(event: CourseCalendarEventData): void {
    this.deletingEvent.set(event);
    this.deleteError.set('');
    this.deleteAllRecurring.set(false);
    this.showDeleteModal.set(true);
  }

  closeDeleteModal(): void {
    this.showDeleteModal.set(false);
    this.deletingEvent.set(null);
  }

  confirmDelete(): void {
    const event = this.deletingEvent();
    if (!event) return;
    this.deleteSubmitting.set(true);
    this.deleteError.set('');

    this.calendarState.deleteCourseCalendarEvent(
      this.courseId,
      event.id,
      this.deleteAllRecurring(),
      () => {
        this.deleteSubmitting.set(false);
        this.closeDeleteModal();
      },
      (err) => {
        this.deleteSubmitting.set(false);
        this.deleteError.set(err?.error?.message || 'Failed to delete event.');
      }
    );
  }
}
