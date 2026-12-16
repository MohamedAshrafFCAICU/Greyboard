import {
  Component, OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { LiveSessionApiService } from '../../api/live-session-api.service';
import { CourseStateService } from '../../services/course-state.service';
import {
  CreateLiveSessionRequest,
  LiveSessionItem,
  LiveSessionViolationItem
} from '../../models/live-session.model';
import { NotificationService } from '../../../../shared/services/notification.service';

@Component({
  selector: 'app-live-sessions',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './live-sessions.component.html',
  styleUrl: './live-sessions.component.css'
})
export class LiveSessionsComponent implements OnInit, OnDestroy {
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly api = inject(LiveSessionApiService);
  private readonly courseState = inject(CourseStateService);
  private readonly notif = inject(NotificationService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  isInstructor = signal(false);
  isDesktopApp = signal(false);
  sessions = signal<LiveSessionItem[]>([]);
  loading = signal(true);
  error = signal('');

  // Create modal
  showCreateModal = false;
  creating = false;
  createForm: CreateLiveSessionRequest = this.defaultForm();

  // Violations modal
  showViolationsModal = false;
  violationsLoading = signal(false);
  selectedSessionForViolations = signal<LiveSessionItem | null>(null);
  violations = signal<LiveSessionViolationItem[]>([]);

  // Strict desktop prompt modal (when student clicks strict session in plain browser)
  strictBlockedSession = signal<LiveSessionItem | null>(null);
  desktopLaunchState = signal<'idle' | 'launching' | 'not-installed'>('idle');
  private desktopLaunchTimer: ReturnType<typeof setTimeout> | null = null;

  ngOnInit(): void {
    this.isDesktopApp.set(!!window.greyboardDesktop?.isProtectedDesktop);
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => {
        this.isInstructor.set(role === 'Creator' || role === 'Instructor');
        this.cdr.markForCheck();
      });

    if (this.courseId) {
      this.loadSessions();
    }
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  private defaultForm(): CreateLiveSessionRequest {
    return {
      title: '',
      description: '',
      scheduledAt: null,
      startImmediately: true,
      isStrictProtected: false,
      enableWatermark: true
    };
  }

  loadSessions(): void {
    this.loading.set(true);
    this.error.set('');
    this.api.getSessions(this.courseId)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: (res) => {
          this.sessions.set(res.data ?? []);
          this.loading.set(false);
          this.cdr.markForCheck();
        },
        error: (err) => {
          this.error.set(err?.error?.message || 'Failed to load live sessions.');
          this.loading.set(false);
          this.cdr.markForCheck();
        }
      });
  }

  openCreateModal(): void {
    this.createForm = this.defaultForm();
    this.showCreateModal = true;
    this.cdr.markForCheck();
  }

  closeCreateModal(): void {
    if (this.creating) return;
    this.showCreateModal = false;
    this.cdr.markForCheck();
  }

  submitCreate(): void {
    if (!this.createForm.title.trim() || this.creating) return;
    this.creating = true;
    this.cdr.markForCheck();

    const payload: CreateLiveSessionRequest = {
      ...this.createForm,
      title: this.createForm.title.trim(),
      description: this.createForm.description?.trim() || undefined,
      scheduledAt: this.createForm.scheduledAt ? new Date(this.createForm.scheduledAt).toISOString() : null
    };

    this.api.createSession(this.courseId, payload)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: (res) => {
          this.creating = false;
          this.showCreateModal = false;
          this.notif.success(res.message || 'Live session created.');
          this.loadSessions();
        },
        error: (err) => {
          this.creating = false;
          this.notif.error(err?.error?.message || 'Failed to create live session.');
          this.cdr.markForCheck();
        }
      });
  }

  startSession(session: LiveSessionItem): void {
    this.api.startSession(this.courseId, session.id)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: () => {
          this.notif.success('Live session is now active.');
          this.loadSessions();
        },
        error: (err) => this.notif.error(err?.error?.message || 'Failed to start session.')
      });
  }

  endSession(session: LiveSessionItem): void {
    this.api.endSession(this.courseId, session.id)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: () => {
          this.notif.success('Live session ended.');
          this.loadSessions();
        },
        error: (err) => this.notif.error(err?.error?.message || 'Failed to end session.')
      });
  }

  deleteSession(session: LiveSessionItem): void {
    this.api.deleteSession(this.courseId, session.id)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: () => {
          this.notif.success('Live session deleted.');
          this.loadSessions();
        },
        error: (err) => this.notif.error(err?.error?.message || 'Failed to delete session.')
      });
  }

  joinSession(session: LiveSessionItem): void {
    if (session.isStrictProtected && !this.isInstructor() && !this.isDesktopApp()) {
      this.strictBlockedSession.set(session);
      this.cdr.markForCheck();
      return;
    }

    this.router.navigate(['/courses', this.courseId, 'live-sessions', session.id, 'room']);
  }

  closeStrictModal(): void {
    if (this.desktopLaunchTimer) {
      clearTimeout(this.desktopLaunchTimer);
      this.desktopLaunchTimer = null;
    }
    this.desktopLaunchState.set('idle');
    this.strictBlockedSession.set(null);
    this.cdr.markForCheck();
  }

  getDesktopDeepLink(session: LiveSessionItem): string {
    const targetUrl = `${window.location.origin}/courses/${this.courseId}/live-sessions/${session.id}/room`;
    return `greyboard://join?url=${encodeURIComponent(targetUrl)}`;
  }

  launchDesktopApp(session: LiveSessionItem): void {
    this.desktopLaunchState.set('launching');
    this.cdr.markForCheck();

    let appOpened = false;
    const markOpened = () => {
      appOpened = true;
      this.desktopLaunchState.set('idle');
      if (this.desktopLaunchTimer) {
        clearTimeout(this.desktopLaunchTimer);
        this.desktopLaunchTimer = null;
      }
      window.removeEventListener('blur', markOpened);
      document.removeEventListener('visibilitychange', onVis);
      this.cdr.markForCheck();
    };
    const onVis = () => {
      if (document.hidden) markOpened();
    };

    window.addEventListener('blur', markOpened, { once: true });
    document.addEventListener('visibilitychange', onVis);

    // Attempt custom OS protocol launch
    window.location.href = this.getDesktopDeepLink(session);

    if (this.desktopLaunchTimer) clearTimeout(this.desktopLaunchTimer);
    this.desktopLaunchTimer = setTimeout(() => {
      window.removeEventListener('blur', markOpened);
      document.removeEventListener('visibilitychange', onVis);
      if (!appOpened) {
        this.desktopLaunchState.set('not-installed');
        this.cdr.markForCheck();
      }
    }, 1800);
  }

  copySessionRoomUrl(session: LiveSessionItem): void {
    const targetUrl = `${window.location.origin}/courses/${this.courseId}/live-sessions/${session.id}/room`;
    navigator.clipboard?.writeText(targetUrl)
      .then(() => this.notif.success('Session link copied.'))
      .catch(() => this.notif.error('Could not copy link.'));
  }

  openViolationsModal(session: LiveSessionItem): void {
    this.selectedSessionForViolations.set(session);
    this.showViolationsModal = true;
    this.violationsLoading.set(true);
    this.violations.set([]);
    this.cdr.markForCheck();

    this.api.getViolations(this.courseId, session.id)
      .pipe(takeUntil(this.destroy$))
      .subscribe({
        next: (res) => {
          this.violations.set(res.data ?? []);
          this.violationsLoading.set(false);
          this.cdr.markForCheck();
        },
        error: (err) => {
          this.notif.error(err?.error?.message || 'Failed to load security violations.');
          this.violationsLoading.set(false);
          this.cdr.markForCheck();
        }
      });
  }

  closeViolationsModal(): void {
    this.showViolationsModal = false;
    this.selectedSessionForViolations.set(null);
    this.cdr.markForCheck();
  }

  formatDate(dateStr?: string | null): string {
    if (!dateStr) return '—';
    const norm = /[Zz]$|[+-]\d{2}:\d{2}$/.test(dateStr) ? dateStr : `${dateStr}Z`;
    return new Date(norm).toLocaleString();
  }
}
