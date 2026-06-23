/**
 * Attendance Management Models
 * 
 * TypeScript interfaces and types for attendance-related data structures.
 * These models align with the backend Attendance Management API.
 */

/**
 * Represents an attendance topic (session/event) for which attendance is tracked
 */
export interface AttendanceTopic {
  /** Unique identifier for the attendance topic */
  id: string;
  
  /** Name of the attendance topic (e.g., "Lab 1", "Lecture 1") */
  topicName: string;
  
  /** Total number of students who have attended this topic */
  totalNumberOfAttendedStudents: number;
  
  /** Point value assigned to this attendance topic */
  totalPoints: number;
  
  /** List of student scans/attendance records for this topic */
  scans: AttendanceScan[];
}

/**
 * Represents an individual student's attendance record (scan)
 */
export interface AttendanceScan {
  /** Unique identifier for this scan record */
  scanId: string;
  
  /** User ID of the student */
  studentUserId: string;
  
  /** Course-specific identifier for the student (e.g., "S2021001") */
  studentIdInCourse: string;
  
  /** Full name of the student */
  studentFullName: string;
}

/**
 * Request payload for generating a QR code
 */
export interface GenerateQRCodeRequest {
  /** Name of the attendance topic */
  topicName: string;
  
  /** Duration in minutes for which the QR code will be valid */
  durationInMinutes: number;
  
  /** Expected number of students who will scan */
  expectedNumberOfStudents: number;
  
  /** Point value (required only for new topics) */
  points?: number;
}

/**
 * Response payload after successfully generating a QR code
 */
export interface QRCodeGenerationResponse {
  /** Unique identifier for the QR code */
  qrCodeId: string;
  
  /** 8-character alphanumeric code embedded in the QR code */
  generatedCode: string;
  
  /** ISO 8601 datetime string indicating when the code expires */
  expiresAt: string;
  
  /** Duration in minutes for which the code is valid */
  durationInMinutes: number;
  
  /** ID of the attendance topic this QR code is for */
  attendanceId: string;
  
  /** Name of the attendance topic */
  topicName: string;
}

/**
 * Request payload for scanning a QR code
 */
export interface ScanQRCodeRequest {
  /** 8-character code extracted from the scanned QR code */
  code: string;
}

/**
 * Request payload for manually adding a student to an attendance topic
 */
export interface AddStudentRequest {
  /** Course-specific identifier for the student */
  studentIdInCourse: string;
}

/**
 * Generic API response wrapper
 */
export interface AttendanceApiResponse<T = null> {
  /** Indicates whether the request was successful */
  success: boolean;
  
  /** Message describing the result */
  message: string;
  
  /** Optional data payload (typed generically) */
  data?: T;
}

/**
 * Response payload for getting the list of attendance topics
 */
export interface AttendanceListResponse {
  /** Indicates whether the request was successful */
  success: boolean;
  
  /** Array of attendance topics */
  data: AttendanceTopic[];
}

/**
 * Represents a student's view of an attendance topic
 */
export interface StudentAttendanceView {
  /** Name of the attendance topic */
  topicName: string;
  
  /** Point value for this topic */
  totalPoints: number;
  
  /** Whether the student has attended this topic */
  hasAttended: boolean;
}
