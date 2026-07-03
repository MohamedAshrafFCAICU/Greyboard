import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { map } from 'rxjs/operators';
import { environment } from '../../../../environments/environment';
import {
  // Dashboard
  GetAdminDashboardResponse,
  // Users
  GetAdminUsersResponse,
  GetAdminUserByIdResponse,
  CreateAdminUserResponse,
  UpdateAdminUserResponse,
  ChangeUserRoleResponse,
  DeactivateUserResponse,
  ReactivateUserResponse,
  DeleteAdminUserResponse,
  ForcePasswordResetResponse,
  RevokeSessionResponse,
  RevokeAllSessionsResponse,
  CreateAdminUserRequest,
  UpdateAdminUserRequest,
  ChangeUserRoleRequest,
  AdminUsersQueryParams,
  // Courses
  GetAdminCoursesResponse,
  GetAdminCourseByIdResponse,
  ArchiveCourseResponse,
  ActivateCourseResponse,
  TransferCourseResponse,
  DeleteAdminCourseResponse,
  TransferCourseRequest,
  AdminCoursesQueryParams,
  // Audit Logs
  GetAuditLogsResponse,
  AuditLogsQueryParams,
  // System Announcements
  GetSystemAnnouncementsResponse,
  GetActiveSystemAnnouncementsResponse,
  CreateSystemAnnouncementResponse,
  UpdateSystemAnnouncementResponse,
  DeleteSystemAnnouncementResponse,
  CreateSystemAnnouncementRequest,
  UpdateSystemAnnouncementRequest,
  // Storage
  GetAdminStorageResponse,
} from '../models/admin.models';


@Injectable({
  providedIn: 'root'
})
export class AdminApiService {
  private readonly baseUrl = `${environment.apiUrl}/admin`;
  private readonly http = inject(HttpClient);

  private ensureUtcDates<T>(obj: any): T {
    if (!obj || typeof obj !== 'object') return obj;
    if (Array.isArray(obj)) {
      return obj.map(item => this.ensureUtcDates(item)) as unknown as T;
    }
    const dateKeys = ['createdOn', 'lastLoginAt', 'expiresAt', 'timestamp', 'publishedAt'];
    const newObj: any = { ...obj };
    for (const key of Object.keys(newObj)) {
      const val = newObj[key];
      if (typeof val === 'string' && dateKeys.includes(key)) {
        if (/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?$/.test(val)) {
          newObj[key] = val + 'Z';
        }
      } else if (val && typeof val === 'object') {
        newObj[key] = this.ensureUtcDates(val);
      }
    }
    return newObj;
  }

  // ─────────────────────────────────────────────
  // 1. Dashboard & Analytics
  // ─────────────────────────────────────────────

  /** GET /api/admin/dashboard */
  getDashboard(): Observable<GetAdminDashboardResponse> {
    return this.http.get<GetAdminDashboardResponse>(`${this.baseUrl}/dashboard`).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  // ─────────────────────────────────────────────
  // 2. User Management
  // ─────────────────────────────────────────────

  /** GET /api/admin/users */
  getUsers(query?: AdminUsersQueryParams): Observable<GetAdminUsersResponse> {
    let params = new HttpParams();
    if (query?.search != null) params = params.set('Search', query.search);
    if (query?.role != null) params = params.set('Role', query.role);
    if (query?.emailVerified != null) params = params.set('EmailVerified', query.emailVerified);
    if (query?.isLockedOut != null) params = params.set('IsLockedOut', query.isLockedOut);
    if (query?.sortBy != null) params = params.set('SortBy', query.sortBy);
    if (query?.sortDescending != null) params = params.set('SortDescending', query.sortDescending);
    if (query?.pageIndex != null) params = params.set('PageIndex', query.pageIndex);
    if (query?.pageSize != null) params = params.set('PageSize', query.pageSize);

    return this.http.get<GetAdminUsersResponse>(`${this.baseUrl}/users`, { params }).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /** GET /api/admin/users/{userId} */
  getUserById(userId: string): Observable<GetAdminUserByIdResponse> {
    return this.http.get<GetAdminUserByIdResponse>(`${this.baseUrl}/users/${userId}`).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /** POST /api/admin/users */
  createUser(request: CreateAdminUserRequest): Observable<CreateAdminUserResponse> {
    return this.http.post<CreateAdminUserResponse>(`${this.baseUrl}/users`, request);
  }

  /** PUT /api/admin/users/{userId} */
  updateUser(userId: string, request: UpdateAdminUserRequest): Observable<UpdateAdminUserResponse> {
    return this.http.put<UpdateAdminUserResponse>(`${this.baseUrl}/users/${userId}`, request);
  }

  /** POST /api/admin/users/{userId}/change-role */
  changeUserRole(userId: string, request: ChangeUserRoleRequest): Observable<ChangeUserRoleResponse> {
    return this.http.post<ChangeUserRoleResponse>(`${this.baseUrl}/users/${userId}/change-role`, request);
  }

  /** POST /api/admin/users/{userId}/deactivate */
  deactivateUser(userId: string): Observable<DeactivateUserResponse> {
    return this.http.post<DeactivateUserResponse>(`${this.baseUrl}/users/${userId}/deactivate`, null);
  }

  /** POST /api/admin/users/{userId}/reactivate */
  reactivateUser(userId: string): Observable<ReactivateUserResponse> {
    return this.http.post<ReactivateUserResponse>(`${this.baseUrl}/users/${userId}/reactivate`, null);
  }

  /** DELETE /api/admin/users/{userId} */
  deleteUser(userId: string): Observable<DeleteAdminUserResponse> {
    return this.http.delete<DeleteAdminUserResponse>(`${this.baseUrl}/users/${userId}`);
  }

  /** POST /api/admin/users/{userId}/force-password-reset */
  forcePasswordReset(userId: string): Observable<ForcePasswordResetResponse> {
    return this.http.post<ForcePasswordResetResponse>(`${this.baseUrl}/users/${userId}/force-password-reset`, null);
  }

  /** POST /api/admin/users/{userId}/sessions/{sessionId}/revoke */
  revokeSession(userId: string, sessionId: string): Observable<RevokeSessionResponse> {
    return this.http.post<RevokeSessionResponse>(
      `${this.baseUrl}/users/${userId}/sessions/${sessionId}/revoke`,
      null
    );
  }

  /** POST /api/admin/users/{userId}/sessions/revoke-all */
  revokeAllSessions(userId: string): Observable<RevokeAllSessionsResponse> {
    return this.http.post<RevokeAllSessionsResponse>(
      `${this.baseUrl}/users/${userId}/sessions/revoke-all`,
      null
    );
  }

  // ─────────────────────────────────────────────
  // 3. Course Oversight
  // ─────────────────────────────────────────────

  /** GET /api/admin/courses */
  getCourses(query?: AdminCoursesQueryParams): Observable<GetAdminCoursesResponse> {
    let params = new HttpParams();
    if (query?.search != null) params = params.set('Search', query.search);
    if (query?.status != null) params = params.set('Status', query.status);
    if (query?.visibility != null) params = params.set('Visibility', query.visibility);
    if (query?.creatorId != null) params = params.set('CreatorId', query.creatorId);
    if (query?.sortBy != null) params = params.set('SortBy', query.sortBy);
    if (query?.sortDescending != null) params = params.set('SortDescending', query.sortDescending);
    if (query?.pageIndex != null) params = params.set('PageIndex', query.pageIndex);
    if (query?.pageSize != null) params = params.set('PageSize', query.pageSize);

    return this.http.get<GetAdminCoursesResponse>(`${this.baseUrl}/courses`, { params }).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /** GET /api/admin/courses/{courseId} */
  getCourseById(courseId: string): Observable<GetAdminCourseByIdResponse> {
    return this.http.get<GetAdminCourseByIdResponse>(`${this.baseUrl}/courses/${courseId}`).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /** POST /api/admin/courses/{courseId}/archive */
  archiveCourse(courseId: string): Observable<ArchiveCourseResponse> {
    return this.http.post<ArchiveCourseResponse>(`${this.baseUrl}/courses/${courseId}/archive`, null);
  }

  /** POST /api/admin/courses/{courseId}/activate */
  activateCourse(courseId: string): Observable<ActivateCourseResponse> {
    return this.http.post<ActivateCourseResponse>(`${this.baseUrl}/courses/${courseId}/activate`, null);
  }

  /** POST /api/admin/courses/{courseId}/transfer */
  transferCourse(courseId: string, request: TransferCourseRequest): Observable<TransferCourseResponse> {
    return this.http.post<TransferCourseResponse>(`${this.baseUrl}/courses/${courseId}/transfer`, request);
  }

  /** DELETE /api/admin/courses/{courseId} */
  deleteCourse(courseId: string): Observable<DeleteAdminCourseResponse> {
    return this.http.delete<DeleteAdminCourseResponse>(`${this.baseUrl}/courses/${courseId}`);
  }

  // ─────────────────────────────────────────────
  // 4. Audit Logs
  // ─────────────────────────────────────────────

  /** GET /api/admin/audit-logs */
  getAuditLogs(query?: AuditLogsQueryParams): Observable<GetAuditLogsResponse> {
    let params = new HttpParams();
    if (query?.userId) params = params.set('UserId', query.userId);
    if (query?.action) params = params.set('Action', query.action);
    if (query?.entityType) params = params.set('EntityType', query.entityType);
    if (query?.fromDate) params = params.set('FromDate', query.fromDate);
    if (query?.toDate) params = params.set('ToDate', query.toDate);
    if (query?.search) params = params.set('Search', query.search);
    if (query?.pageIndex != null) params = params.set('PageIndex', query.pageIndex);
    if (query?.pageSize != null) params = params.set('PageSize', query.pageSize);

    return this.http.get<GetAuditLogsResponse>(`${this.baseUrl}/audit-logs`, { params }).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  // ─────────────────────────────────────────────
  // 5. System Announcements
  // ─────────────────────────────────────────────

  /** GET /api/admin/announcements — Admin only: all statuses */
  getSystemAnnouncements(): Observable<GetSystemAnnouncementsResponse> {
    return this.http.get<GetSystemAnnouncementsResponse>(`${this.baseUrl}/announcements`).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /**
   * GET /api/admin/announcements/active — Public route (no Admin role required).
   * Returns unexpired announcements filtered by the current user's role.
   */
  getActiveSystemAnnouncements(): Observable<GetActiveSystemAnnouncementsResponse> {
    return this.http.get<GetActiveSystemAnnouncementsResponse>(`${this.baseUrl}/announcements/active`).pipe(
      map(res => this.ensureUtcDates(res))
    );
  }

  /** POST /api/admin/announcements */
  createSystemAnnouncement(
    request: CreateSystemAnnouncementRequest
  ): Observable<CreateSystemAnnouncementResponse> {
    return this.http.post<CreateSystemAnnouncementResponse>(`${this.baseUrl}/announcements`, request);
  }

  /** PUT /api/admin/announcements/{announcementId} */
  updateSystemAnnouncement(
    announcementId: string,
    request: UpdateSystemAnnouncementRequest
  ): Observable<UpdateSystemAnnouncementResponse> {
    return this.http.put<UpdateSystemAnnouncementResponse>(
      `${this.baseUrl}/announcements/${announcementId}`,
      request
    );
  }

  /** DELETE /api/admin/announcements/{announcementId} */
  deleteSystemAnnouncement(announcementId: string): Observable<DeleteSystemAnnouncementResponse> {
    return this.http.delete<DeleteSystemAnnouncementResponse>(
      `${this.baseUrl}/announcements/${announcementId}`
    );
  }

  // ─────────────────────────────────────────────
  // 6. Storage Management
  // ─────────────────────────────────────────────

  /** GET /api/admin/storage */
  getStorageBreakdown(): Observable<GetAdminStorageResponse> {
    return this.http.get<GetAdminStorageResponse>(`${this.baseUrl}/storage`);
  }
}