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

  start(): void {
    if (this.pollingEnabled) return;
    this.pollingEnabled = true;

    this.timerSubscription = interval(15000).subscribe(() => {
      this.tick();
    });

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
      return;
    }

    if (typeof document !== 'undefined') {
      const activeEl = document.activeElement;
      if (activeEl && (
        activeEl.tagName === 'INPUT' ||
        activeEl.tagName === 'TEXTAREA' ||
        activeEl.getAttribute('contenteditable') === 'true'
      )) {
        return;
      }
      if (document.querySelector('.modal.show') || document.querySelector('.modal-backdrop') || document.querySelector('.cdk-overlay-backdrop')) {
        return;
      }
    }

    const url = this.router.url;
    const hasToken = !!(localStorage.getItem('accessToken') ?? sessionStorage.getItem('accessToken'));

    if (!hasToken || url.includes('/login') || url.includes('/signup') || url.includes('/confirm') || url.includes('/reset') || url.includes('/forgot-password') || url.includes('/desktop-sso')) {
      return;
    }

    this.notificationState.refreshSilent();

    this.refreshSubject.next(url);

    if (url === '/courses' || url.startsWith('/courses?')) {
      this.courseState.loadEnrolledCourses(undefined, true);
      return;
    }

    if (url === '/courses/archived' || url.startsWith('/courses/archived?')) {
      this.courseState.loadArchivedCourses(undefined);
      return;
    }

    if (url === '/calendar' || url.startsWith('/calendar?')) {
      this.personalCalendarState.loadAggregatedCalendar(undefined, true);
      return;
    }

    if (url === '/profile' || url.startsWith('/profile?')) {
      this.profileService.getProfile().subscribe();
      return;
    }

    const courseMatch = url.match(/^\/courses\/([^\/]+)(?:\/([^\/?]+))?/);
    if (courseMatch) {
      const courseId = courseMatch[1];
      const tab = courseMatch[2] || '';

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
