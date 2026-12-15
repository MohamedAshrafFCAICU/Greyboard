
import { ApiResponse } from '../../../shared/models/api-response.model';


export interface AttendanceTopic {
  id: string;

  topicName: string;

  totalNumberOfAttendedStudents: number;

  totalPoints: number;

  isPublished?: boolean;

  scans: AttendanceScan[];
}

export interface AttendanceScan {
  scanId: string;

  studentUserId: string;

  studentIdInCourse: string;

  studentFullName: string;
}

export interface GenerateQRCodeRequest {
  topicName: string;

  durationInMinutes: number;

  expectedNumberOfStudents: number;

  points?: number;
}

export interface QRCodeGenerationResponse {
  qrCodeId: string;

  generatedCode: string;

  expiresAt: string;

  durationInMinutes: number;

  attendanceId: string;

  topicName: string;
}
export interface ScanQRCodeRequest {
  code: string;
}


export interface AddStudentRequest {
  studentIdInCourse: string;
}

export type AttendanceApiResponse<T = null> = ApiResponse<T>;


export interface AttendanceListResponse {
  success: boolean;

  data: AttendanceTopic[];
}

export interface StudentAttendanceView {
  topicName: string;

  totalPoints: number;

  hasAttended: boolean;
}
