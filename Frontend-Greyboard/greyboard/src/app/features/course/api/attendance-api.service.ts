import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import {
  AttendanceScan,
  GenerateQRCodeRequest,
  QRCodeGenerationResponse,
  ScanQRCodeRequest,
  AddStudentRequest,
  AttendanceApiResponse,
  AttendanceListResponse
} from '../models/attendance.model';

/**
 * AttendanceApiService
 * 
 * Handles all HTTP communication with the backend Attendance Management API.
 * All methods automatically include the Bearer token via HTTP interceptor.
 */
@Injectable({
  providedIn: 'root'
})
export class AttendanceApiService {
  private baseUrl = `${environment.apiUrl}/course`;
  
  private readonly http = inject(HttpClient);

  /**
   * Generate a QR code for an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param request - The QR code generation parameters
   * @returns Observable with the generated QR code data
   */
  generateQRCode(
    courseId: string,
    request: GenerateQRCodeRequest
  ): Observable<AttendanceApiResponse<QRCodeGenerationResponse>> {
    return this.http.post<AttendanceApiResponse<QRCodeGenerationResponse>>(
      `${this.baseUrl}/${courseId}/attendance/generate`,
      request
    );
  }

  /**
   * Scan a QR code to record student attendance
   * 
   * @param courseId - The unique identifier for the course
   * @param request - The scan request containing the extracted code
   * @returns Observable with the scan result
   */
  scanQRCode(
    courseId: string,
    request: ScanQRCodeRequest
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/scan`,
      request
    );
  }

  /**
   * Manually add a student to an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @param request - The add student request containing the student ID
   * @returns Observable with the operation result
   */
  addStudentManually(
    courseId: string,
    attendanceId: string,
    request: AddStudentRequest
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/students`,
      request
    );
  }

  /**
   * Get the list of all attendance topics for a course
   * 
   * @param courseId - The unique identifier for the course
   * @returns Observable with the list of attendance topics
   */
  getAttendanceList(
    courseId: string
  ): Observable<AttendanceListResponse> {
    return this.http.get<AttendanceListResponse>(
      `${this.baseUrl}/${courseId}/attendance`
    );
  }

  /**
   * Get the list of student scans for a specific attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @returns Observable with the list of scans
   */
  getStudentScans(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse<AttendanceScan[]>> {
    return this.http.get<AttendanceApiResponse<AttendanceScan[]>>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans`
    );
  }

  /**
   * Delete an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic to delete
   * @returns Observable with the operation result
   */
  deleteAttendanceTopic(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}`
    );
  }

  /**
   * Remove a student's scan from an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @param scanId - The unique identifier for the scan to remove
   * @returns Observable with the operation result
   */
  removeScan(
    courseId: string,
    attendanceId: string,
    scanId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans/${scanId}`
    );
  }

  /**
   * Publish grades for an attendance topic
   *
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @returns Observable with the operation result
   */
  publishGrades(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/grades/attendance/${attendanceId}/publish`,
      {}
    );
  }
}
