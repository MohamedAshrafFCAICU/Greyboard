import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { AdminApiService } from '../api/admin-api.service';
import {
  // Dashboard
  AdminDashboardData,
  // Users
  AdminUserListItem,
  AdminUserDetailData,
  AdminCreatedUserData,
  CreateAdminUserRequest,
  UpdateAdminUserRequest,
  ChangeUserRoleRequest,
  AdminUsersQueryParams,
  PaginatedResult,
  // Courses
  AdminCourseListItem,
  TransferCourseRequest,
  AdminCoursesQueryParams,
  // Audit Logs
  AuditLogItem,
  AuditLogsQueryParams,
  // System Announcements
  SystemAnnouncementData,
  CreateSystemAnnouncementRequest,
  UpdateSystemAnnouncementRequest,
  // Storage
  AdminStorageData,
} from '../models/admin.models';

@Injectable({
  providedIn: 'root'
})
export class AdminStateService {
  private readonly adminApi = inject(AdminApiService);

  // ── Dashboard ──
  private dashboardSubject = new BehaviorSubject<AdminDashboardData | null>(null);

  // ── Users ──
  private usersSubject = new BehaviorSubject<PaginatedResult<AdminUserListItem> | null>(null);
  private selectedUserSubject = new BehaviorSubject<AdminUserDetailData | null>(null);

  // ── Courses ──
  private coursesSubject = new BehaviorSubject<PaginatedResult<AdminCourseListItem> | null>(null);
  private selectedCourseSubject = new BehaviorSubject<AdminCourseListItem | null>(null);

  // ── Audit Logs ──
  private auditLogsSubject = new BehaviorSubject<PaginatedResult<AuditLogItem> | null>(null);

  // ── System Announcements ──
  private announcementsSubject = new BehaviorSubject<SystemAnnouncementData[]>([]);
  private activeAnnouncementsSubject = new BehaviorSubject<SystemAnnouncementData[]>([]);

  // ── Storage ──
  private storageSubject = new BehaviorSubject<AdminStorageData | null>(null);

  // ── Global loading / error ──
  private loadingSubject = new BehaviorSubject<boolean>(false);
  private errorSubject = new BehaviorSubject<string>('');

  // Public observables
  dashboard$: Observable<AdminDashboardData | null> = this.dashboardSubject.asObservable();
  users$: Observable<PaginatedResult<AdminUserListItem> | null> = this.usersSubject.asObservable();
  selectedUser$: Observable<AdminUserDetailData | null> = this.selectedUserSubject.asObservable();
  courses$: Observable<PaginatedResult<AdminCourseListItem> | null> = this.coursesSubject.asObservable();
  selectedCourse$: Observable<AdminCourseListItem | null> = this.selectedCourseSubject.asObservable();
  auditLogs$: Observable<PaginatedResult<AuditLogItem> | null> = this.auditLogsSubject.asObservable();
  announcements$: Observable<SystemAnnouncementData[]> = this.announcementsSubject.asObservable();
  activeAnnouncements$: Observable<SystemAnnouncementData[]> = this.activeAnnouncementsSubject.asObservable();
  storage$: Observable<AdminStorageData | null> = this.storageSubject.asObservable();
  loading$: Observable<boolean> = this.loadingSubject.asObservable();
  error$: Observable<string> = this.errorSubject.asObservable();

  // ─────────────────────────────────────────────
  // 1. Dashboard & Analytics
  // ─────────────────────────────────────────────

  loadDashboard(silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.adminApi.getDashboard().subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.dashboardSubject.next(response.data);
        }
        if (!silent) this.loadingSubject.next(false);
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load admin dashboard:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load dashboard');
          this.loadingSubject.next(false);
        }
      }
    });
  }

  // ─────────────────────────────────────────────
  // 2. User Management
  // ─────────────────────────────────────────────

  loadUsers(query?: AdminUsersQueryParams, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.adminApi.getUsers(query).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.usersSubject.next(response.data);
        }
        if (!silent) this.loadingSubject.next(false);
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load users:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load users');
          this.usersSubject.next(null);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  loadUserById(userId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.getUserById(userId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.selectedUserSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load user details');
        this.selectedUserSubject.next(null);
        this.loadingSubject.next(false);
      }
    });
  }

  createUser(
    request: CreateAdminUserRequest,
    onSuccess?: (data: AdminCreatedUserData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.createUser(request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Reload the list to reflect the new user
          this.loadUsers();
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to create user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to create user');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updateUser(
    userId: string,
    request: UpdateAdminUserRequest,
    onSuccess?: (data: AdminUserListItem) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.updateUser(userId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          // Patch the user in the current paginated list
          const current = this.usersSubject.value;
          if (current) {
            const updatedItems = current.items.map(u =>
              u.id === userId ? response.data! : u
            );
            this.usersSubject.next({ ...current, items: updatedItems });
          }
          // Clear selected user to force a fresh detail load
          this.selectedUserSubject.next(null);
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to update user');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  changeUserRole(
    userId: string,
    request: ChangeUserRoleRequest,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.changeUserRole(userId, request).subscribe({
      next: (response) => {
        if (response.success) {
          // Reload user detail and list to reflect the role change
          this.loadUserById(userId);
          this.loadUsers();
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to change user role:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to change user role');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deactivateUser(
    userId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.deactivateUser(userId).subscribe({
      next: (response) => {
        if (response.success) {
          this.patchUserLockedState(userId, true);
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to deactivate user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to deactivate user');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  reactivateUser(
    userId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.reactivateUser(userId).subscribe({
      next: (response) => {
        if (response.success) {
          this.patchUserLockedState(userId, false);
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to reactivate user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to reactivate user');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deleteUser(
    userId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.deleteUser(userId).subscribe({
      next: (response) => {
        if (response.success) {
          const current = this.usersSubject.value;
          if (current) {
            this.usersSubject.next({
              ...current,
              items: current.items.filter(u => u.id !== userId),
              totalCount: current.totalCount - 1,
            });
          }
          if (this.selectedUserSubject.value?.id === userId) {
            this.selectedUserSubject.next(null);
          }
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete user:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to delete user');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  forcePasswordReset(
    userId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.forcePasswordReset(userId).subscribe({
      next: (response) => {
        if (response.success) onSuccess?.();
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to force password reset:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to reset password');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  revokeSession(
    userId: string,
    sessionId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.revokeSession(userId, sessionId).subscribe({
      next: (response) => {
        if (response.success) {
          // Remove the session from the selected user's active sessions
          const current = this.selectedUserSubject.value;
          if (current) {
            this.selectedUserSubject.next({
              ...current,
              activeSessions: current.activeSessions.filter(s => s.sessionId !== sessionId),
            });
          }
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to revoke session:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to revoke session');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  revokeAllSessions(
    userId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.revokeAllSessions(userId).subscribe({
      next: (response) => {
        if (response.success) {
          const current = this.selectedUserSubject.value;
          if (current) {
            this.selectedUserSubject.next({ ...current, activeSessions: [] });
          }
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to revoke all sessions:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to revoke all sessions');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  // ─────────────────────────────────────────────
  // 3. Course Oversight
  // ─────────────────────────────────────────────

  loadCourses(query?: AdminCoursesQueryParams, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.adminApi.getCourses(query).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.coursesSubject.next(response.data);
        }
        if (!silent) this.loadingSubject.next(false);
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load courses:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load courses');
          this.coursesSubject.next(null);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  loadCourseById(courseId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.getCourseById(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.selectedCourseSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load course:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load course details');
        this.selectedCourseSubject.next(null);
        this.loadingSubject.next(false);
      }
    });
  }

  archiveCourse(
    courseId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.archiveCourse(courseId).subscribe({
      next: (response) => {
        if (response.success) {
          this.patchCourseStatus(courseId, 'Archived');
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to archive course:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to archive course');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  activateCourse(
    courseId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.activateCourse(courseId).subscribe({
      next: (response) => {
        if (response.success) {
          this.patchCourseStatus(courseId, 'Active');
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to activate course:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to activate course');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  transferCourse(
    courseId: string,
    request: TransferCourseRequest,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.transferCourse(courseId, request).subscribe({
      next: (response) => {
        if (response.success) {
          // Reload the course detail to reflect the new owner
          this.loadCourseById(courseId);
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to transfer course:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to transfer course');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deleteCourse(
    courseId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.deleteCourse(courseId).subscribe({
      next: (response) => {
        if (response.success) {
          const current = this.coursesSubject.value;
          if (current) {
            this.coursesSubject.next({
              ...current,
              items: current.items.filter(c => c.id !== courseId),
              totalCount: current.totalCount - 1,
            });
          }
          if (this.selectedCourseSubject.value?.id === courseId) {
            this.selectedCourseSubject.next(null);
          }
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete course:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to delete course');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  // ─────────────────────────────────────────────
  // 4. Audit Logs
  // ─────────────────────────────────────────────

  loadAuditLogs(query?: AuditLogsQueryParams, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.adminApi.getAuditLogs(query).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.auditLogsSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load audit logs:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load audit logs');
        this.auditLogsSubject.next(null);
        this.loadingSubject.next(false);
      }
    });
  }

  // ─────────────────────────────────────────────
  // 5. System Announcements
  // ─────────────────────────────────────────────

  loadSystemAnnouncements(silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next('');

    this.adminApi.getSystemAnnouncements().subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const items = Array.isArray(response.data)
            ? response.data
            : ((response.data as any)?.items || (response.data as any)?.data || (response.data as any)?.announcements || []);
          this.announcementsSubject.next(items);
        }
        if (!silent) this.loadingSubject.next(false);
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load system announcements:', err);
          this.errorSubject.next(err?.error?.message || 'Failed to load announcements');
          this.announcementsSubject.next([]);
          this.loadingSubject.next(false);
        }
      }
    });
  }

  loadActiveSystemAnnouncements(): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.getActiveSystemAnnouncements().subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const items = Array.isArray(response.data)
            ? response.data
            : ((response.data as any)?.items || (response.data as any)?.data || (response.data as any)?.announcements || []);
          this.activeAnnouncementsSubject.next(items);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load active announcements:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load active announcements');
        this.activeAnnouncementsSubject.next([]);
        this.loadingSubject.next(false);
      }
    });
  }

  createSystemAnnouncement(
    request: CreateSystemAnnouncementRequest,
    onSuccess?: (data: SystemAnnouncementData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.createSystemAnnouncement(request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const current = Array.isArray(this.announcementsSubject.value) ? this.announcementsSubject.value : [];
          this.announcementsSubject.next([response.data, ...current]);
          this.loadSystemAnnouncements();
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to create system announcement:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to create announcement');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  updateSystemAnnouncement(
    announcementId: string,
    request: UpdateSystemAnnouncementRequest,
    onSuccess?: (data: SystemAnnouncementData) => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.updateSystemAnnouncement(announcementId, request).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const current = Array.isArray(this.announcementsSubject.value) ? this.announcementsSubject.value : [];
          const updated = current.map(a =>
            a.id === announcementId ? response.data! : a
          );
          this.announcementsSubject.next(updated);
          this.loadSystemAnnouncements();
          onSuccess?.(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to update system announcement:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to update announcement');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  deleteSystemAnnouncement(
    announcementId: string,
    onSuccess?: () => void,
    onError?: (err: any) => void
  ): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.deleteSystemAnnouncement(announcementId).subscribe({
      next: (response) => {
        if (response.success) {
          const current = Array.isArray(this.announcementsSubject.value) ? this.announcementsSubject.value : [];
          this.announcementsSubject.next(
            current.filter(a => a.id !== announcementId)
          );
          this.loadSystemAnnouncements();
          onSuccess?.();
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to delete system announcement:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to delete announcement');
        this.loadingSubject.next(false);
        onError?.(err);
      }
    });
  }

  // ─────────────────────────────────────────────
  // 6. Storage Management
  // ─────────────────────────────────────────────

  loadStorageBreakdown(): void {
    this.loadingSubject.next(true);
    this.errorSubject.next('');

    this.adminApi.getStorageBreakdown().subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.storageSubject.next(response.data);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load storage breakdown:', err);
        this.errorSubject.next(err?.error?.message || 'Failed to load storage data');
        this.loadingSubject.next(false);
      }
    });
  }

  // ─────────────────────────────────────────────
  // Private Helpers
  // ─────────────────────────────────────────────

  /** Patches isLockedOut on a user in the paginated list and in the selected user detail. */
  private patchUserLockedState(userId: string, isLockedOut: boolean): void {
    const current = this.usersSubject.value;
    if (current) {
      const updatedItems = current.items.map(u =>
        u.id === userId ? { ...u, isLockedOut } : u
      );
      this.usersSubject.next({ ...current, items: updatedItems });
    }
    const detail = this.selectedUserSubject.value;
    if (detail?.id === userId) {
      this.selectedUserSubject.next({ ...detail, isLockedOut });
    }
  }

  /** Patches the status field on a course in the paginated list and in the selected course. */
  private patchCourseStatus(courseId: string, status: 'Active' | 'Archived'): void {
    const current = this.coursesSubject.value;
    if (current) {
      const updatedItems = current.items.map(c =>
        c.id === courseId ? { ...c, status } : c
      );
      this.coursesSubject.next({ ...current, items: updatedItems });
    }
    const detail = this.selectedCourseSubject.value;
    if (detail?.id === courseId) {
      this.selectedCourseSubject.next({ ...detail, status });
    }
  }
}
