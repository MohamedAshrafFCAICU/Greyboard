export type UserRole = 'Creator' | 'Instructor' | 'Student';

export interface ApiResponse<T = null> {
  statusCode: number;
  success: boolean;
  isSuccess?: boolean;  
  message: string;
  timestamp?: string;
  data?: T;
  errors?: { field: string; message: string }[];
}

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
  visibility: 0 | 1;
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

export interface CourseListItemResponse {
  courseId: string;
  courseName: string;
  courseCode: string | null;
  description: string | null;
  coverImageUrl: string | null;
  numberOfStudentsEnrolled: number;
  creatorName: string;
  userRole: UserRole | null;
  idGenType?: 0 | 1; 
}

export interface PaginatedResponse<T> {
  items: T[];
  pageIndex: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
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

export type CreateModuleResponse = ApiResponse<ModuleData>;

export type GetAllModulesResponse = ApiResponse<ModuleData[]>;

export type GetModuleByIdResponse = ApiResponse<ModuleData>;

export type UpdateModuleResponse = ApiResponse<ModuleData>;

export type DeleteModuleResponse = ApiResponse<null>;

export type ReorderModulesResponse = ApiResponse<ModuleData[]>;
