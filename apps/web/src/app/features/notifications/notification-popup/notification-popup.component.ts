import {
  Component, inject, OnInit, OnDestroy, Output, EventEmitter,
  ElementRef, HostListener, ViewChild, AfterViewInit, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { NotificationStateService } from '../services/notification-state.service';
import { NotificationResponse, NotificationType } from '../models/notification.model';

@Component({
  selector: 'app-notification-popup',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './notification-popup.component.html',
  styleUrl: './notification-popup.component.css',
})
export class NotificationPopupComponent implements OnInit, OnDestroy, AfterViewInit {
  @Output() close = new EventEmitter<void>();
  @ViewChild('scrollContainer') scrollContainer!: ElementRef<HTMLDivElement>;

  private readonly notificationState = inject(NotificationStateService);
  private readonly router = inject(Router);
  private readonly elRef = inject(ElementRef);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  notifications: NotificationResponse[] = [];
  loading = false;
  allLoaded = false;


  private readonly typeConfig: Record<NotificationType, { icon: string; color: string }> = {
    NewAssignment:              { icon: 'fa-solid fa-file-pen',            color: '#4f46e5' },
    NewQuiz:                    { icon: 'fa-solid fa-clipboard-question',  color: '#7c3aed' },
    NewAnnouncement:            { icon: 'fa-solid fa-bullhorn',            color: '#0891b2' },
    AssignmentDeadlineReminder: { icon: 'fa-solid fa-clock',               color: '#ea580c' },
    NewContent:                 { icon: 'fa-solid fa-book-open',           color: '#059669' },
    GradePublished:             { icon: 'fa-solid fa-chart-simple',        color: '#2563eb' },
    ExternalGradeAdded:         { icon: 'fa-solid fa-chart-simple',        color: '#2563eb' },
    AcceptedInCourse:           { icon: 'fa-solid fa-circle-check',        color: '#16a34a' },
    DeadlineExceededForGrading: { icon: 'fa-solid fa-list-check',              color: '#d97706' },
    StudentJoinedWaitList:      { icon: 'fa-solid fa-user-plus',           color: '#ca8a04' },
    AssignedAsInstructor:       { icon: 'fa-solid fa-chalkboard-user',     color: '#0d9488' },
    SystemAnnouncement:         { icon: 'fa-solid fa-tower-broadcast',     color: '#dc2626' },
    NewAnnouncementComment:     { icon: 'fa-solid fa-comments',            color: '#0891b2' },
    QuizLaunched:               { icon: 'fa-solid fa-circle-play',         color: '#7c3aed' },
    NewCalendarEvent:           { icon: 'fa-solid fa-calendar-plus',       color: '#0d9488' },
    GradeUpdated:               { icon: 'fa-solid fa-chart-simple',        color: '#2563eb' },
  };

  getIcon(type: NotificationType): string {
    return this.typeConfig[type]?.icon ?? 'fa-solid fa-bell';
  }

  getIconColor(type: NotificationType): string {
    return this.typeConfig[type]?.color ?? '#6b7280';
  }

  getIconBg(type: NotificationType): string {
    const hex = this.getIconColor(type);
    // Convert hex to rgba with low opacity
    const r = parseInt(hex.slice(1, 3), 16);
    const g = parseInt(hex.slice(3, 5), 16);
    const b = parseInt(hex.slice(5, 7), 16);
    return `rgba(${r}, ${g}, ${b}, 0.1)`;
  }


  ngOnInit(): void {
    this.notificationState.notifications$
      .pipe(takeUntil(this.destroy$))
      .subscribe(n => {
        this.notifications = n;
        this.cdr.markForCheck();
      });

    this.notificationState.loading$
      .pipe(takeUntil(this.destroy$))
      .subscribe(l => {
        this.loading = l;
        this.cdr.markForCheck();
      });

    this.notificationState.allLoaded$
      .pipe(takeUntil(this.destroy$))
      .subscribe(a => {
        this.allLoaded = a;
        this.cdr.markForCheck();
      });
  }

  ngAfterViewInit(): void {
    // No-op — scroll handled by template (scroll) event
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }


  @HostListener('document:click', ['$event'])
  onDocumentClick(event: MouseEvent): void {
    // If click happened outside this component AND outside the bell button
    const target = event.target as HTMLElement;
    if (!this.elRef.nativeElement.contains(target) && !target.closest('.notif-trigger')) {
      this.close.emit();
    }
  }


  onScroll(): void {
    if (this.loading || this.allLoaded) return;

    const el = this.scrollContainer.nativeElement;
    const threshold = 40;
    if (el.scrollTop + el.clientHeight >= el.scrollHeight - threshold) {
      this.notificationState.loadMore();
    }
  }


  onNotificationClick(notification: NotificationResponse): void {
    if (!notification.isRead) {
      this.notificationState.markAsRead(notification.id);
    }

    // System announcements have no target page — just mark as read
    if (notification.type === 'SystemAnnouncement') {
      return;
    }

    const route = this.resolveRoute(notification);
    if (route) {
      this.router.navigate(route);
    }

    this.close.emit();
  }


  relativeTime(dateStr: string): string {
    // If the backend sends UTC without the 'Z' suffix or offset, append 'Z' to ensure UTC parsing
    const normalizedDateStr = (dateStr.endsWith('Z') || /[+-]\d{2}:\d{2}$/.test(dateStr))
      ? dateStr
      : `${dateStr}Z`;

    const now = Date.now();
    const then = new Date(normalizedDateStr).getTime();
    const diffSec = Math.floor((now - then) / 1000);

    if (diffSec < 0 || diffSec < 60) return 'Just now';
    const diffMin = Math.floor(diffSec / 60);
    if (diffMin < 60) return `${diffMin}m ago`;
    const diffHr = Math.floor(diffMin / 60);
    if (diffHr < 24) return `${diffHr}h ago`;
    const diffDay = Math.floor(diffHr / 24);
    if (diffDay < 7) return `${diffDay}d ago`;
    const diffWeek = Math.floor(diffDay / 7);
    if (diffWeek < 4) return `${diffWeek}w ago`;
    return new Date(normalizedDateStr).toLocaleDateString();
  }


  private resolveRoute(n: NotificationResponse): string[] | null {
    const base = ['/courses', n.courseId];

    switch (n.type) {
      case 'NewAnnouncement':
      case 'NewAnnouncementComment':
        return [...base, 'announcements'];

      case 'NewAssignment':
      case 'NewQuiz':
      case 'QuizLaunched':
      case 'AssignmentDeadlineReminder':
      case 'DeadlineExceededForGrading':
        return [...base, 'classwork'];

      case 'NewContent':
        return [...base, 'content'];

      case 'NewCalendarEvent':
        return [...base, 'calendar'];

      case 'GradePublished':
      case 'ExternalGradeAdded':
      case 'GradeUpdated':
        return [...base, 'grades'];

      case 'AcceptedInCourse':
        return base;

      case 'StudentJoinedWaitList':
        return [...base, 'people'];

      case 'AssignedAsInstructor':
        return base;

      case 'SystemAnnouncement':
        return null;

      default:
        return base;
    }
  }
}
