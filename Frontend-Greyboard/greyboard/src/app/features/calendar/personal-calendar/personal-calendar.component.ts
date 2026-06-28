import { Component, OnInit, OnDestroy, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { Subject, takeUntil } from 'rxjs';

import { PersonalCalendarStateServiceService } from '../services/personal-calendar-state-service.service';
import {
  AggregatedCalendarEventData,
  CreatePersonalCalendarEventRequest,
  UpdatePersonalCalendarEventRequest,
} from '../models/personal-calendar.model';

@Component({
  selector: 'app-personal-calendar',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule],
  templateUrl: './personal-calendar.component.html',
  styleUrl: './personal-calendar.component.css'
})
export class PersonalCalendarComponent implements OnInit, OnDestroy {
  private readonly calendarState = inject(PersonalCalendarStateServiceService);
  private readonly fb            = inject(FormBuilder);
  private readonly destroy$      = new Subject<void>();

  readonly events$  = this.calendarState.aggregatedEvents$;
  readonly loading$ = this.calendarState.loading$;
  readonly error$   = this.calendarState.error$;

  // ── Calendar navigation ───────────────────────────────────────
  currentYear  = signal(new Date().getFullYear());
  currentMonth = signal(new Date().getMonth() + 1);
  selectedDate = signal<Date | null>(new Date());

  calendarWeeks    = signal<(Date | null)[][]>([]);
  eventsByDate     = signal<Map<string, AggregatedCalendarEventData[]>>(new Map());
  selectedDayEvents = signal<AggregatedCalendarEventData[]>([]);

  readonly weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  // ── Create / Edit modal ───────────────────────────────────────
  showFormModal  = signal(false);
  isEditMode     = signal(false);
  editingEvent   = signal<AggregatedCalendarEventData | null>(null);
  formSubmitting = signal(false);
  formError      = signal('');
  eventForm!: FormGroup;

  // ── Delete modal ──────────────────────────────────────────────
  showDeleteModal   = signal(false);
  deletingEvent     = signal<AggregatedCalendarEventData | null>(null);
  deleteSubmitting  = signal(false);
  deleteError       = signal('');
  deleteAllRecurring = signal(false);

  // ── Recurring update modal ────────────────────────────────────
  showRecurringModal   = signal(false);
  recurringUpdateEvent = signal<AggregatedCalendarEventData | null>(null);

  // ── Color presets ─────────────────────────────────────────────
  readonly colorPresets = [
    '#3b82f6', '#10b981', '#f59e0b', '#ef4444',
    '#8b5cf6', '#ec4899', '#06b6d4', '#84cc16'
  ];
  selectedColor = signal('#3b82f6');

  get monthLabel(): string {
    return new Date(this.currentYear(), this.currentMonth() - 1, 1)
      .toLocaleDateString('en-US', { month: 'long', year: 'numeric' });
  }

  get isRecurringValue(): boolean {
    return !!this.eventForm?.get('isRecurring')?.value;
  }

  ngOnInit(): void {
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

  // ── Data ──────────────────────────────────────────────────────

  private loadCurrentMonth(): void {
    this.calendarState.loadAggregatedCalendar({
      year: this.currentYear(),
      month: this.currentMonth(),
    });
    this.buildCalendarGrid();
  }

  private rebuildEventMap(events: AggregatedCalendarEventData[]): void {
    const map = new Map<string, AggregatedCalendarEventData[]>();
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

  // ── Grid ──────────────────────────────────────────────────────

  private buildCalendarGrid(): void {
    const year  = this.currentYear();
    const month = this.currentMonth();
    const firstDay = new Date(year, month - 1, 1).getDay();
    const daysInMonth = new Date(year, month, 0).getDate();

    const cells: (Date | null)[] = [
      ...Array(firstDay).fill(null),
      ...Array.from({ length: daysInMonth }, (_, i) => new Date(year, month - 1, i + 1)),
    ];
    while (cells.length % 7 !== 0) cells.push(null);

    const weeks: (Date | null)[][] = [];
    for (let i = 0; i < cells.length; i += 7) weeks.push(cells.slice(i, i + 7));
    this.calendarWeeks.set(weeks);
  }

  // ── Navigation ────────────────────────────────────────────────

  prevMonth(): void {
    let m = this.currentMonth() - 1, y = this.currentYear();
    if (m < 1) { m = 12; y--; }
    this.currentMonth.set(m); this.currentYear.set(y);
    this.loadCurrentMonth();
  }

  nextMonth(): void {
    let m = this.currentMonth() + 1, y = this.currentYear();
    if (m > 12) { m = 1; y++; }
    this.currentMonth.set(m); this.currentYear.set(y);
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

  isToday(d: Date | null): boolean {
    if (!d) return false;
    const t = new Date();
    return d.getFullYear() === t.getFullYear() && d.getMonth() === t.getMonth() && d.getDate() === t.getDate();
  }

  isSelected(d: Date | null): boolean {
    if (!d || !this.selectedDate()) return false;
    return this.toDateKey(d) === this.toDateKey(this.selectedDate()!);
  }

  getEventsForDay(d: Date | null): AggregatedCalendarEventData[] {
    if (!d) return [];
    return this.eventsByDate().get(this.toDateKey(d)) ?? [];
  }

  getDotsForDay(d: Date | null): AggregatedCalendarEventData[] {
    return this.getEventsForDay(d).slice(0, 5);
  }

  getOverflowCount(d: Date | null): number {
    return Math.max(0, this.getEventsForDay(d).length - 5);
  }

  formatTime(iso: string): string {
    return new Date(iso).toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit', hour12: true });
  }

  formatDate(iso: string): string {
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

  isPersonalEvent(ev: AggregatedCalendarEventData): boolean {
    return ev.eventSource === 'personal';
  }

  dotColor(ev: AggregatedCalendarEventData): string {
    return ev.color || '#6b7280';
  }

  sourceBadgeClass(ev: AggregatedCalendarEventData): string {
    return ev.eventSource === 'course' ? 'badge-course' : 'badge-personal';
  }

  eventTypeBadgeClass(eventType: string | null): string {
    const map: Record<string, string> = {
      Lecture: 'badge-lecture', Lab: 'badge-lab', Exam: 'badge-exam',
      Meeting: 'badge-meeting', Assignment: 'badge-assignment', Quiz: 'badge-quiz', Other: 'badge-other',
    };
    return eventType ? (map[eventType] ?? 'badge-other') : '';
  }

  private toDatetimeLocal(iso: string): string {
    if (!iso) return '';
    const d = new Date(iso);
    const pad = (n: number) => String(n).padStart(2, '0');
    return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
  }

  private toIso(dt: string): string {
    const s = dt.length === 16 ? `${dt}:00` : dt;
    return new Date(s).toISOString();
  }

  // ── Form ──────────────────────────────────────────────────────

  private buildForm(): void {
    this.eventForm = this.fb.group({
      title:             ['', [Validators.required, Validators.minLength(2), Validators.maxLength(200)]],
      description:       [''],
      startDateTime:     ['', Validators.required],
      endDateTime:       ['', Validators.required],
      isRecurring:       [false],
      recurrenceEndDate: [null],
    });
  }

  get f() { return this.eventForm.controls; }

  // ── Open Create ───────────────────────────────────────────────

  openCreateModal(): void {
    this.isEditMode.set(false);
    this.editingEvent.set(null);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.selectedColor.set('#3b82f6');

    const base = this.selectedDate() ?? new Date();
    const pad  = (n: number) => String(n).padStart(2, '0');
    const datePart = `${base.getFullYear()}-${pad(base.getMonth() + 1)}-${pad(base.getDate())}`;

    this.eventForm.reset({
      title: '', description: '',
      startDateTime: `${datePart}T09:00`,
      endDateTime:   `${datePart}T10:00`,
      isRecurring: false, recurrenceEndDate: null,
    });
    this.showFormModal.set(true);
  }

  // ── Open Edit ─────────────────────────────────────────────────

  openEditModal(ev: AggregatedCalendarEventData): void {
    this.isEditMode.set(true);
    this.editingEvent.set(ev);
    this.formError.set('');
    this.formSubmitting.set(false);
    this.selectedColor.set(ev.color || '#3b82f6');

    this.eventForm.patchValue({
      title:         ev.title,
      description:   ev.description ?? '',
      startDateTime: this.toDatetimeLocal(ev.startDateTime),
      endDateTime:   this.toDatetimeLocal(ev.endDateTime),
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
      this.formError.set('End date & time must be after start date & time.'); return;
    }
    if (!this.isEditMode() && new Date(v.startDateTime) <= new Date()) {
      this.formError.set('Start date & time must be in the future.'); return;
    }
    if (v.isRecurring && !v.recurrenceEndDate) {
      this.formError.set('Recurrence end date is required for recurring events.'); return;
    }
    if (v.isRecurring && new Date(v.recurrenceEndDate) <= new Date(v.startDateTime)) {
      this.formError.set('Recurrence end date must be after start date.'); return;
    }

    this.formSubmitting.set(true);
    this.formError.set('');

    if (this.isEditMode() && this.editingEvent()) {
      const ev = this.editingEvent()!;
      if (ev.isRecurring) {
        this.recurringUpdateEvent.set(ev);
        this.showFormModal.set(false);
        this.formSubmitting.set(false);
        this.showRecurringModal.set(true);
      } else {
        this.doUpdate(ev.id, false);
      }
    } else {
      const request: CreatePersonalCalendarEventRequest = {
        title:             v.title.trim(),
        description:       v.description?.trim() ?? '',
        startDateTime:     this.toIso(v.startDateTime),
        endDateTime:       this.toIso(v.endDateTime),
        color:             this.selectedColor(),
        isRecurring:       v.isRecurring,
        recurrenceEndDate: v.isRecurring ? this.toIso(v.recurrenceEndDate) : null,
      };
      this.calendarState.createPersonalCalendarEvent(
        request,
        () => { this.formSubmitting.set(false); this.closeFormModal(); },
        (err) => { this.formSubmitting.set(false); this.formError.set(err?.error?.message || 'Failed to create event.'); }
      );
    }
  }

  // ── Recurring update ──────────────────────────────────────────

  confirmRecurringUpdate(updateAll: boolean): void {
    const ev = this.recurringUpdateEvent();
    if (!ev) return;
    this.showRecurringModal.set(false);
    this.showFormModal.set(true);
    this.formSubmitting.set(true);
    this.doUpdate(ev.id, updateAll);
  }

  cancelRecurringUpdate(): void {
    this.showRecurringModal.set(false);
    this.recurringUpdateEvent.set(null);
    this.formSubmitting.set(false);
  }

  private doUpdate(eventId: string, updateAllInGroup: boolean): void {
    const v = this.eventForm.value;
    const request: UpdatePersonalCalendarEventRequest = {
      title:           v.title.trim(),
      description:     v.description?.trim() ?? '',
      startDateTime:   this.toIso(v.startDateTime),
      endDateTime:     this.toIso(v.endDateTime),
      color:           this.selectedColor(),
      updateAllInGroup,
    };
    this.calendarState.updatePersonalCalendarEvent(
      eventId, request,
      () => { this.formSubmitting.set(false); this.closeFormModal(); },
      (err) => { this.formSubmitting.set(false); this.formError.set(err?.error?.message || 'Failed to update event.'); }
    );
  }

  // ── Delete ────────────────────────────────────────────────────

  openDeleteModal(ev: AggregatedCalendarEventData): void {
    this.deletingEvent.set(ev);
    this.deleteError.set('');
    this.deleteAllRecurring.set(false);
    this.showDeleteModal.set(true);
  }

  closeDeleteModal(): void {
    this.showDeleteModal.set(false);
    this.deletingEvent.set(null);
  }

  confirmDelete(): void {
    const ev = this.deletingEvent();
    if (!ev) return;
    this.deleteSubmitting.set(true);
    this.deleteError.set('');
    this.calendarState.deletePersonalCalendarEvent(
      ev.id, this.deleteAllRecurring(),
      () => { this.deleteSubmitting.set(false); this.closeDeleteModal(); },
      (err) => { this.deleteSubmitting.set(false); this.deleteError.set(err?.error?.message || 'Failed to delete event.'); }
    );
  }
}
