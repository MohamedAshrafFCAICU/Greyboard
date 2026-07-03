import { Injectable, inject, NgZone, OnDestroy } from '@angular/core';
import { Router } from '@angular/router';
import { interval, Subscription, fromEvent, Subject } from 'rxjs';
import { CourseStateService } from '../../features/course/services/course-state.service';
import { GradesStateService } from '../../features/course/services/grades-state.service';
import { ClassworkStateService } from '../../features/course/services/classwork-state.service';
import { AdminStateService } from '../../features/admin/services/admin-state.service';
import { NotificationStateService } from '../../features/notifications/services/notification-state.service';
import { AnnouncementStateService } from '../../features/course/services/announcement-state.service';
import { CalendarStateService } from '../../features/course/services/calendar-state.service';
import { AttendanceStateService } from '../../features/course/services/attendance-state.service';
import { PersonalCalendarStateService } from '../../features/calendar/services/personal-calendar-state.service';
import { ProfileService } from '../../features/user/services/profile.service';

@Injectable({
  providedIn: 'root'
})
export class AutoRefreshService implements OnDestroy {
  private readonly router = inject(Router);
  private readonly ngZone = inject(NgZone);
  private readonly courseState = inject(CourseStateService);
  private readonly gradesState = inject(GradesStateService);
  private readonly classworkState = inject(ClassworkStateService);
  private readonly adminState = inject(AdminStateService);
  private readonly notificationState = inject(NotificationStateService);
  private readonly announcementState = inject(AnnouncementStateService);
  private readonly calendarState = inject(CalendarStateService);
  private readonly attendanceState = inject(AttendanceStateService);
  private readonly personalCalendarState = inject(PersonalCalendarStateService);
  private readonly profileService = inject(ProfileService);
  
  private readonly refreshSubject = new Subject<string>();
  readonly refresh$ = this.refreshSubject.asObservable();
  
  private timerSubscription?: Subscription;
  private visibilitySubscription?: Subscription;
  private pollingEnabled = false;

  /**
   * Start global background auto-refresh polling.
   */
  start(): void {
    if (this.pollingEnabled) return;
    this.pollingEnabled = true;

    // Tick every 15 seconds
    this.timerSubscription = interval(15000).subscribe(() => {
      this.tick();
    });

    // Also tick immediately when user returns to the browser tab after being away
    if (typeof document !== 'undefined') {
      this.visibilitySubscription = fromEvent(document, 'visibilitychange').subscribe(() => {
        if (!document.hidden && this.pollingEnabled) {
          this.tick();
        }
      });
    }
  }

  stop(): void {
    this.pollingEnabled = false;
    this.timerSubscription?.unsubscribe();
    this.visibilitySubscription?.unsubscribe();
  }

  private tick(): void {
    if (typeof document !== 'undefined' && document.hidden) {
      // Don't poll while the browser tab is hidden/minimized
      return;
    }

    // Don't poll if user is actively typing or inside an input field or modal
    if (typeof document !== 'undefined') {
      const activeEl = document.activeElement;
      if (activeEl && (
        activeEl.tagName === 'INPUT' ||
        activeEl.tagName === 'TEXTAREA' ||
        activeEl.getAttribute('contenteditable') === 'true'
      )) {
        return;
      }
      // Check if any Bootstrap or custom modal overlay is open
      if (document.querySelector('.modal.show') || document.querySelector('.modal-backdrop') || document.querySelector('.cdk-overlay-backdrop')) {
        return;
      }
    }

    const url = this.router.url;

    // Skip polling on login or auth screens
    if (url.includes('/login') || url.includes('/signup') || url.includes('/confirm') || url.includes('/reset')) {
      return;
    }

    // Always silently refresh topbar notifications badge
    this.notificationState.refreshSilent();

    // Trigger local listeners for URL-specific custom component refreshes
    this.refreshSubject.next(url);

    // 1. Enrolled Courses Dashboard
    if (url === '/courses' || url.startsWith('/courses?')) {
      this.courseState.loadEnrolledCourses(undefined, true);
      return;
    }

    // 1.1 Archived Courses Dashboard
    if (url === '/courses/archived' || url.startsWith('/courses/archived?')) {
      this.courseState.loadArchivedCourses(undefined);
      return;
    }

    // 1.2 Personal Calendar
    if (url === '/calendar' || url.startsWith('/calendar?')) {
      this.personalCalendarState.loadAggregatedCalendar(undefined, true);
      return;
    }

    // 1.3 User Profile
    if (url === '/profile' || url.startsWith('/profile?')) {
      this.profileService.getProfile().subscribe();
      return;
    }

    // 2. Course Sub-pages (/courses/:courseId/...)
    const courseMatch = url.match(/^\/courses\/([^\/]+)(?:\/([^\/?]+))?/);
    if (courseMatch) {
      const courseId = courseMatch[1];
      const tab = courseMatch[2] || '';

      // Refresh course metadata silently
      this.courseState.loadCourse(courseId, true);

      if (tab === 'grades') {
        this.gradesState.loadGradebook(courseId, true);
      } else if (tab === 'classwork') {
        const quizMatch = url.match(/\/quiz\/([^\/]+)\/show-submissions/);
        if (quizMatch) {
          this.classworkState.loadSubmissions(courseId, quizMatch[1], true);
        } else {
          this.classworkState.loadQuizzes(courseId, true);
          this.classworkState.loadAssignments(courseId, true);
        }
      } else if (tab === 'modules' || tab === 'content') {
        this.courseState.loadAllModules(courseId, true);
      } else if (tab === 'announcements') {
        this.announcementState.loadAnnouncements(courseId, true);
      } else if (tab === 'calendar') {
        this.calendarState.loadCourseCalendarEvents(courseId, undefined, true);
      } else if (tab === 'attendance') {
        this.attendanceState.loadAttendanceTopics(courseId, true);
      } else if (tab === 'assignments') {
        const submissionMatch = url.match(/\/assignments\/([^\/]+)\/submissions/);
        if (submissionMatch) {
          this.classworkState.loadAssignmentSubmissions(courseId, submissionMatch[1], true);
        }
      }
      return;
    }

    // 3. Admin routes (/admin/...)
    if (url.startsWith('/admin')) {
      if (url.includes('/user-management') || url.includes('/users')) {
        this.adminState.loadUsers(undefined, true);
      } else if (url.includes('/course-oversight') || url.includes('/courses')) {
        this.adminState.loadCourses(undefined, true);
      } else if (url.includes('/activity-logs')) {
        this.adminState.loadAuditLogs(undefined, true);
      } else if (url.includes('/system-announcements') || url.includes('/announcements')) {
        this.adminState.loadSystemAnnouncements(true);
      } else {
        // Default admin dashboard
        this.adminState.loadDashboard(true);
      }
      return;
    }
  }

  ngOnDestroy(): void {
    this.stop();
  }
}
