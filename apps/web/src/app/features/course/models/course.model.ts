export type UserRole = 'Creator' | 'Instructor' | 'Student';

import { ApiResponse, PaginatedResponse } from '../../../shared/models/api-response.model';
export type { ApiResponse, PaginatedResponse };

export interface CourseInfo {
  courseId: string;
  courseName: string;
  courseCode: string;
  description: string;
  coverImageUrl: string | null;
  generatedCode: string;
  maxStudents: number;
  specifiedDomain: string | null;
  coursePolicy: string | null;
  gradingPolicy: string | null;
  numberOfStudentsEnrolled: number;
  allowWaitlist: boolean;
  allowDownloads?: boolean;
  restrictToSingleDevice?: boolean;
  visibility: 0 | 1;
  status?: number | string;
  isArchived?: boolean;
  idGenType?: 0 | 1;
  userRole: UserRole;
  studentIdInCourse: string | null;
}

export interface UpdateCourseRequest {
  courseName: string;
  courseCode: string;
  description: string;
  coverImageUrl: string | null;
  visibility: 0 | 1;
  maxStudents: number;
  allowWaitlist: boolean;
  allowDownloads?: boolean;
  restrictToSingleDevice?: boolean;
  specifiedDomain: string | null;
  idGenType: 0 | 1;
  coursePolicy: string | null;
  gradingPolicy: string | null;
}

export interface CreateCourseRequest {
  CourseName: string;           
  CourseCode?: string;
  Description?: string;
  MaxStudents?: number;
  SpecifiedDomain?: string;
  CoursePolicy?: string;
  GradingPolicy?: string;
  IdGenType?: 0 | 1;
  AllowWaitlist?: boolean;
  AllowDownloads?: boolean;
  RestrictToSingleDevice?: boolean;
  Visibility?: 0 | 1;
  CoverImageUrl?: string;       
  coverImage?: File;
}

export interface CreateCourseData {
  courseId: string;
  courseName: string;
  joinCode: string;
  generatedCode?: string;
  coverImageUrl: string;
}

export interface DeleteCourseOptions {
  deleteCourse: boolean;
  deleteAnnouncements: boolean;
  deleteClasswork: boolean;
  deleteContent: boolean;
  deletePeople: boolean;
  deleteCalendar: boolean;
  deleteGrades: boolean;
  deleteAttendance: boolean;
}

export interface CourseListItemResponse {
  courseId: string;
  courseName: string;
  courseCode: string | null;
  description: string | null;
  coverImageUrl: string | null;
  numberOfStudentsEnrolled: number;
  creatorName: string;
  userRole: UserRole | null;
  enrollmentDate: string;
  idGenType?: 0 | 1;
  allowDownloads?: boolean;
  restrictToSingleDevice?: boolean;
}


export interface GetPublicCoursesParams {
  search?: string;
  pageIndex?: number;
  pageSize?: number;
}

export interface GetEnrolledCoursesParams {
  search?: string;
}

export interface GetArchivedCoursesParams {
  search?: string;
}

export interface JoinCourseRequest {
  generatedCode?: string;     
  studentIdInCourse?: string; 
  courseId?: string;
  deviceId?: string;
  deviceName?: string;
  devicePlatform?: string;
}

export interface CourseEnrollmentItemResponse {
  userId: string;
  firstName: string;
  lastName: string;
  email: string;
  profilePicUrl: string | null;
  studentIdInCourse: string | null;
  role: 'Student' | 'Instructor';
  enrollmentRequestedAt: string;
  boundDeviceName?: string | null;
  boundDevicePlatform?: string | null;
  deviceBoundAt?: string | null;
  hasBoundDevice?: boolean;
}

export interface WaitingListItemResponse {
  userId: string;
  firstName: string;
  lastName: string;
  email: string;
  profilePicUrl: string | null;
  studentIdInCourse: string | null;
  requestedAt: string;
}

export interface CourseEnrollmentsResponse {
  numberOfStudents: number;
  enrollments: CourseEnrollmentItemResponse[];
}

export interface WaitingListResponse {
  pendingRequests: WaitingListItemResponse[];
}

export interface RespondToEnrollmentRequest {
  enrollmentUserId: string;
  response: 0 | 1; // 0 = Reject, 1 = Accept
}

export interface RespondToEnrollmentsBulkRequest {
  enrollmentUserIds: string[];
  response: 0 | 1;
}

export interface RespondToEnrollmentsBulkResponse {
  totalProcessed: number;
  acceptedCount: number;
  rejectedCount: number;
  rejectedDueToCapacityCount: number;
}

export interface ManageEnrollmentRequest {
  enrollmentUserId: string;
  action: 0 | 1; // 0 = Remove, 1 = AssignInstructor
}
export interface CreateModuleRequest{
  name: string;
  description?: string;
}

export interface UpdateModuleRequest {
  name: string;
  description?: string;
}

export interface ReorderModulesRequest {
  moduleIds: string[];
}

export interface ModuleData { 
  moduleId: string;
  courseId: string;
  name: string;
  description: string | null;
  orderIndex: number;
  createdOn: string;
}

export interface UploadModuleMaterialRequest {
  file: File;
  isDownloadable?: boolean;
  isScreenProtected?: boolean;
}

export interface UpdateMaterialRestrictionsRequest {
  isDownloadable: boolean;
  isScreenProtected: boolean;
}

export interface ModuleMaterialData {
  id: string;
  moduleId: string;
  fileName: string;
  filePath: string;
  fileExtension: string;
  fileSize: number;
  orderIndex: number;
  isDownloadable: boolean;
  isScreenProtected: boolean;
  createdOn: string;
}

export interface GetModuleMaterial {
  material: ModuleMaterialData[];
}

export interface ReorderMaterialRequest { 
  materialIds: string[];
}

export type CreateModuleResponse = ApiResponse<ModuleData>;

export type GetAllModulesResponse = ApiResponse<ModuleData[]>;

export type GetModuleByIdResponse = ApiResponse<ModuleData>;

export type UpdateModuleResponse = ApiResponse<ModuleData>;

export type DeleteModuleResponse = ApiResponse<null>;

export type ReorderModulesResponse = ApiResponse<ModuleData[]>;

export type UploadModuleMaterialResponse = ApiResponse<ModuleMaterialData>;

export type GetModuleMaterialResponse = ApiResponse<ModuleMaterialData[]>;

export type DownloadModuleMaterialErrorResponse = ApiResponse<null>;

export type DeleteModuleMaterialResponse = ApiResponse<null>;

export type ReorderMaterialResponse = ApiResponse<ModuleMaterialData[]>;

export type GetAllModulesWithMaterialsResponse = ApiResponse<(ModuleData & { materials: ModuleMaterialData[] })[]>;