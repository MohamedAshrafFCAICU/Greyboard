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

@Injectable({
  providedIn: 'root'
})
export class AttendanceApiService {
  private baseUrl = `${environment.apiUrl}/course`;

  private readonly http = inject(HttpClient);

  generateQRCode(
    courseId: string,
    request: GenerateQRCodeRequest
  ): Observable<AttendanceApiResponse<QRCodeGenerationResponse>> {
    return this.http.post<AttendanceApiResponse<QRCodeGenerationResponse>>(
      `${this.baseUrl}/${courseId}/attendance/generate`,
      request
    );
  }

  scanQRCode(
    courseId: string,
    request: ScanQRCodeRequest
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/scan`,
      request
    );
  }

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


  getAttendanceList(
    courseId: string
  ): Observable<AttendanceListResponse> {
    return this.http.get<AttendanceListResponse>(
      `${this.baseUrl}/${courseId}/attendance`
    );
  }


  getStudentScans(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse<AttendanceScan[]>> {
    return this.http.get<AttendanceApiResponse<AttendanceScan[]>>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans`
    );
  }

  deleteAttendanceTopic(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}`
    );
  }


  removeScan(
    courseId: string,
    attendanceId: string,
    scanId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans/${scanId}`
    );
  }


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
