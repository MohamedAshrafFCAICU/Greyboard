import { ApiResponse, PaginatedResponse } from '../../../shared/models/api-response.model';
export type { ApiResponse };


export type PaginatedResult<T> = PaginatedResponse<T>;


export interface RegistrationTrendItem {
    date: string;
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

export type UserRole = 'Admin' | 'User' | 'Instructor' | 'Student' | 'TeachingAssistant';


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
    createdOn: string;
    lastLoginAt: string | null;
    activeSessionsCount: number;
    coursesCreatedCount: number;
    coursesEnrolledCount: number;
}

export interface UserSessionData {
    sessionId: string;
    deviceOs: string;
    deviceType: string;
    browserName: string;
    browserVersion: string;
    ipAddress: string;
    locationCountry: string;
    locationCity: string;
    createdOn: string;
    expiresAt: string;
    status: string;
}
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


export type CourseStatus = 'Active' | 'Archived';
export type CourseVisibility = 'Public' | 'Private';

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
    createdOn: string;
}

export interface TransferCourseRequest {
    newOwnerId: string;
}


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

export interface AuditLogItem {
    id: string;
    performedByUserId: string;
    performedByUserName: string;
    action: string;
    entityType: string;
    entityId: string;
    description: string;
    oldValues: string | null;
    newValues: string | null;
    ipAddress: string;
    timestamp: string;
}

export interface AuditLogsQueryParams {
    userId?: string;
    action?: string;
    entityType?: string;
    fromDate?: string;
    toDate?: string;
    search?: string;
    pageIndex?: number;
    pageSize?: number;
}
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
    status: string;
    targetRole: UserRole | null;
    createdByUserName: string;
    publishedAt: string | null;
    expiresAt: string | null;
    createdOn: string;
}

export interface CreateSystemAnnouncementRequest {
    title: string;
    content: string;
    priority: AnnouncementPriority;
    targetRole: UserRole | null;
    expiresAt: string | null;
}

export interface UpdateSystemAnnouncementRequest {
    title: string;
    content: string;
    priority: AnnouncementPriority;
    targetRole: UserRole | null;
    expiresAt: string | null;
}
export interface AdminStorageData {
    totalBytes: number;
    profilePicturesBytes: number;
    courseMaterialsBytes: number;
    assignmentsBytes: number;
    submissionsBytes: number;
    attachmentsBytes: number;
    tempBytes: number;
    totalFormatted: string;
}

export type GetAdminDashboardResponse = ApiResponse<AdminDashboardData>;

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

export type GetAdminCoursesResponse = ApiResponse<PaginatedResult<AdminCourseListItem>>;
export type GetAdminCourseByIdResponse = ApiResponse<AdminCourseListItem>;
export type ArchiveCourseResponse = ApiResponse<null>;
export type ActivateCourseResponse = ApiResponse<null>;
export type TransferCourseResponse = ApiResponse<null>;
export type DeleteAdminCourseResponse = ApiResponse<null>;

export type GetAuditLogsResponse = ApiResponse<PaginatedResult<AuditLogItem>>;

export type GetSystemAnnouncementsResponse = ApiResponse<SystemAnnouncementData[]>;
export type GetActiveSystemAnnouncementsResponse = ApiResponse<SystemAnnouncementData[]>;
export type CreateSystemAnnouncementResponse = ApiResponse<SystemAnnouncementData>;
export type UpdateSystemAnnouncementResponse = ApiResponse<SystemAnnouncementData>;
export type DeleteSystemAnnouncementResponse = ApiResponse<null>;

export type GetAdminStorageResponse = ApiResponse<AdminStorageData>;
