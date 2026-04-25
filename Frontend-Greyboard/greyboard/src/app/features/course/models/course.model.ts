// models/course.model.ts

export type UserRole = 'Creator' | 'Instructor' | 'Student';

export interface ApiResponse<T = null> {
  statusCode: number;
  success: boolean;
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
  coursePolicy: string | null;
  gradingPolicy: string | null;
  numberOfStudentsEnrolled: number;
  userRole: UserRole;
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
