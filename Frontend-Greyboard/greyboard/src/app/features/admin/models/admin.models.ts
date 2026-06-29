export interface ApiResponse<T = null> {
    statusCode: number;
    success: boolean;
    isSuccess?: boolean;
    message: string;
    timestamp?: string;
    data?: T;
    errors?: { field: string; message: string }[];
}

// ─────────────────────────────────────────────
// Shared — Pagination
// ─────────────────────────────────────────────

export interface PaginatedResult<T> {
    items: T[];
    pageIndex: number;
    pageSize: number;
    totalCount: number;
    totalPages: number;
}

// ─────────────────────────────────────────────
// 1. Dashboard & Analytics
// ─────────────────────────────────────────────

export interface RegistrationTrendItem {
    date: string;   // ISO 8601 UTC
    count: number;
}

export interface TopCourseByEnrollment {
    courseId: string;
    courseName: string;
    courseCode: string;
    enrollmentCount: number;
}

export interface DashboardStorageUsage {
    totalBytes: number;
    totalFormatted: string;
    profilePicturesBytes: number;
    courseMaterialsBytes: number;
}

export interface AdminDashboardData {
    totalUsers: number;
    activeSessionsCount: number;
    totalCourses: number;
    activeCourses: number;
    archivedCourses: number;
    totalEnrollments: number;
    pendingEnrollments: number;
    totalAssignments: number;
    totalQuizzes: number;
    unverifiedEmailUsers: number;
    newUsersThisMonth: number;
    storageUsage: DashboardStorageUsage;
    userRegistrationTrend: RegistrationTrendItem[];
    topCoursesByEnrollment: TopCourseByEnrollment[];
    plagiarismReportsCount: number;
    cheatingReportsCount: number;
}

// ─────────────────────────────────────────────
// 2. User Management
// ─────────────────────────────────────────────

export type UserRole = 'Admin' | 'User' | 'Instructor' | 'Student' | 'TeachingAssistant';

/** Returned in the paginated list — GET /api/admin/users */
export interface AdminUserListItem {
    id: string;
    firstName: string;
    lastName: string;
    email: string;
    title: string;
    country: string;
    emailConfirmed: boolean;
    isLockedOut: boolean;
    roles: UserRole[];
    createdOn: string;            // ISO 8601 UTC
    lastLoginAt: string | null;
    activeSessionsCount: number;
    coursesCreatedCount: number;
    coursesEnrolledCount: number;
}

/** Active session entry nested in the user detail response */
export interface UserSessionData {
    sessionId: string;
    deviceOs: string;
    deviceType: string;
    browserName: string;
    browserVersion: string;
    ipAddress: string;
    locationCountry: string;
    locationCity: string;
    createdOn: string;            // ISO 8601 UTC
    expiresAt: string;            // ISO 8601 UTC
    status: string;               // "Active" | "Expired" | ...
}

/** Returned by GET /api/admin/users/{userId} — extended profile */
export interface AdminUserDetailData {
    id: string;
    firstName: string;
    lastName: string;
    email: string;
    emailConfirmed: boolean;
    isLockedOut: boolean;
    roles: UserRole[];
    dateOfBirth: string | null;
    failedAccessCount: number;
    lockoutEnd: string | null;
    activeSessions: UserSessionData[];
}

// ── User Request Models ──

export interface CreateAdminUserRequest {
    firstName: string;
    lastName: string;
    email: string;
    password: string;
    title: string;
    role: UserRole;
}

export interface UpdateAdminUserRequest {
    firstName: string;
    lastName: string;
    title: string;
    country?: string;
}

export interface ChangeUserRoleRequest {
    role: UserRole;
}

// ── User Query Params ──

export interface AdminUsersQueryParams {
    search?: string;
    role?: UserRole;
    emailVerified?: boolean;
    isLockedOut?: boolean;
    sortBy?: 'name' | 'email' | 'createdon';
    sortDescending?: boolean;
    pageIndex?: number;
    pageSize?: number;
}

// ── User Created Response (201) ──

export interface AdminCreatedUserData {
    id: string;
    firstName: string;
    lastName: string;
    email: string;
    title: string;
    emailConfirmed: boolean;
    roles: UserRole[];
    createdOn: string;
}

// ─────────────────────────────────────────────
// 3. Course Oversight
// ─────────────────────────────────────────────

export type CourseStatus = 'Active' | 'Archived';
export type CourseVisibility = 'Public' | 'Private';

/** Returned in the paginated list — GET /api/admin/courses */
export interface AdminCourseListItem {
    id: string;
    courseName: string;
    courseCode: string;
    generatedCode: string;
    creatorName: string;
    status: CourseStatus;
    visibility: CourseVisibility;
    enrollmentCount: number;
    maxStudents: number;
    pendingEnrollments: number;
    assignmentCount: number;
    quizCount: number;
    createdOn: string;            // ISO 8601 UTC
}

export interface TransferCourseRequest {
    newOwnerId: string;           // GUID of the new instructor owner
}

// ── Course Query Params ──

export interface AdminCoursesQueryParams {
    search?: string;
    status?: CourseStatus;
    visibility?: CourseVisibility;
    creatorId?: string;
    sortBy?: 'name' | 'enrollment' | 'createdon';
    sortDescending?: boolean;
    pageIndex?: number;
    pageSize?: number;
}

// ─────────────────────────────────────────────
// 4. Audit Logs
// ─────────────────────────────────────────────

export interface AuditLogItem {
    id: string;
    performedByUserId: string;
    performedByUserName: string;
    action: string;               // e.g. "RoleChange" | "LoginFailed" | "CourseDelete"
    entityType: string;           // e.g. "User" | "Course" | "Session"
    entityId: string;
    description: string;
    oldValues: string | null;
    newValues: string | null;
    ipAddress: string;
    timestamp: string;            // ISO 8601 UTC
}

export interface AuditLogsQueryParams {
    userId?: string;
    action?: string;
    entityType?: string;
    fromDate?: string;            // ISO 8601 UTC
    toDate?: string;              // ISO 8601 UTC
    search?: string;
    pageIndex?: number;
    pageSize?: number;
}

// ─────────────────────────────────────────────
// 5. System Announcements
// ─────────────────────────────────────────────

export enum AnnouncementPriority {
    Low = 0,
    Normal = 1,
    High = 2,
    Critical = 3,
}

export interface SystemAnnouncementData {
    id: string;
    title: string;
    content: string;
    priority: AnnouncementPriority;
    status: string;               // "Published" | "Draft" | "Expired"
    targetRole: UserRole | null;  // null = all roles
    createdByUserName: string;
    publishedAt: string | null;
    expiresAt: string | null;
    createdOn: string;            // ISO 8601 UTC
}

export interface CreateSystemAnnouncementRequest {
    title: string;
    content: string;
    priority: AnnouncementPriority;
    targetRole: UserRole | null;
    expiresAt: string | null;     // ISO 8601 UTC
}

export interface UpdateSystemAnnouncementRequest {
    title: string;
    content: string;
    priority: AnnouncementPriority;
    targetRole: UserRole | null;
    expiresAt: string | null;
}

// ─────────────────────────────────────────────
// 6. Storage Management
// ─────────────────────────────────────────────

export interface AdminStorageData {
    totalBytes: number;
    profilePicturesBytes: number;
    courseMaterialsBytes: number;
    assignmentsBytes: number;
    submissionsBytes: number;
    attachmentsBytes: number;
    tempBytes: number;
    totalFormatted: string;       // e.g. "104.01 MB"
}

// ─────────────────────────────────────────────
// Response Type Aliases
// ─────────────────────────────────────────────

// Dashboard
export type GetAdminDashboardResponse = ApiResponse<AdminDashboardData>;

// Users
export type GetAdminUsersResponse = ApiResponse<PaginatedResult<AdminUserListItem>>;
export type GetAdminUserByIdResponse = ApiResponse<AdminUserDetailData>;
export type CreateAdminUserResponse = ApiResponse<AdminCreatedUserData>;
export type UpdateAdminUserResponse = ApiResponse<AdminUserListItem>;
export type ChangeUserRoleResponse = ApiResponse<null>;
export type DeactivateUserResponse = ApiResponse<null>;
export type ReactivateUserResponse = ApiResponse<null>;
export type DeleteAdminUserResponse = ApiResponse<null>;
export type ForcePasswordResetResponse = ApiResponse<null>;
export type RevokeSessionResponse = ApiResponse<null>;
export type RevokeAllSessionsResponse = ApiResponse<null>;

// Courses
export type GetAdminCoursesResponse = ApiResponse<PaginatedResult<AdminCourseListItem>>;
export type GetAdminCourseByIdResponse = ApiResponse<AdminCourseListItem>;
export type ArchiveCourseResponse = ApiResponse<null>;
export type ActivateCourseResponse = ApiResponse<null>;
export type TransferCourseResponse = ApiResponse<null>;
export type DeleteAdminCourseResponse = ApiResponse<null>;

// Audit Logs
export type GetAuditLogsResponse = ApiResponse<PaginatedResult<AuditLogItem>>;

// System Announcements
export type GetSystemAnnouncementsResponse = ApiResponse<SystemAnnouncementData[]>;
export type GetActiveSystemAnnouncementsResponse = ApiResponse<SystemAnnouncementData[]>;
export type CreateSystemAnnouncementResponse = ApiResponse<SystemAnnouncementData>;
export type UpdateSystemAnnouncementResponse = ApiResponse<SystemAnnouncementData>;
export type DeleteSystemAnnouncementResponse = ApiResponse<null>;

// Storage
export type GetAdminStorageResponse = ApiResponse<AdminStorageData>;