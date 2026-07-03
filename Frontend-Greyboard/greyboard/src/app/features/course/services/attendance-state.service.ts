import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable, finalize } from 'rxjs';
import { AttendanceApiService } from '../api/attendance-api.service';
import {
  AttendanceTopic,
  GenerateQRCodeRequest,
  QRCodeGenerationResponse,
  AttendanceApiResponse
} from '../models/attendance.model';
import { extractAttendanceError } from '../utils/attendance-error.util';

/**
 * AttendanceStateService
 * 
 * Manages attendance state using RxJS BehaviorSubjects.
 * Provides observables for components to react to attendance data changes.
 * Handles loading, error, and current QR code state.
 */
@Injectable({
  providedIn: 'root'
})
export class AttendanceStateService {
  
  private readonly attendanceApi = inject(AttendanceApiService);

  // BehaviorSubject for attendance topics list
  private attendanceTopicsSubject = new BehaviorSubject<AttendanceTopic[] | null>(null);
  attendanceTopics$: Observable<AttendanceTopic[] | null> = this.attendanceTopicsSubject.asObservable();

  // BehaviorSubject for loading state
  private loadingSubject = new BehaviorSubject<boolean>(false);
  loading$: Observable<boolean> = this.loadingSubject.asObservable();

  // BehaviorSubject for error state
  private errorSubject = new BehaviorSubject<string | null>(null);
  error$: Observable<string | null> = this.errorSubject.asObservable();

  // BehaviorSubject for current QR code generation response
  private currentQRCodeSubject = new BehaviorSubject<QRCodeGenerationResponse | null>(null);
  currentQRCode$: Observable<QRCodeGenerationResponse | null> = this.currentQRCodeSubject.asObservable();

  /**
   * Load all attendance topics for a course
   * 
   * @param courseId - The unique identifier for the course
   */
  loadAttendanceTopics(courseId: string, silent = false): void {
    if (!silent) {
      this.loadingSubject.next(true);
    }
    this.errorSubject.next(null);
    
    this.attendanceApi.getAttendanceList(courseId)
      .pipe(finalize(() => {
        if (!silent) {
          this.loadingSubject.next(false);
        }
      }))
      .subscribe({
        next: (response) => {
          if (response.success && response.data) {
            this.attendanceTopicsSubject.next(response.data);
          }
        },
        error: (err) => {
          if (!silent) {
            console.error('Failed to load attendance topics:', err);
            this.errorSubject.next(extractAttendanceError(err));
          }
        }
      });
  }

  /**
   * Generate a QR code for an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param request - The QR code generation parameters
   */
  generateQRCode(courseId: string, request: GenerateQRCodeRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    
    this.attendanceApi.generateQRCode(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success && response.data) {
            this.currentQRCodeSubject.next(response.data);
            // Refresh the attendance topics list to show the new/updated topic
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to generate QR code:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  /**
   * Scan a QR code to record student attendance
   * 
   * @param courseId - The unique identifier for the course
   * @param code - The 8-character code extracted from the scanned QR code
   * @returns Observable with the scan result
   */
  scanQRCode(courseId: string, code: string): Observable<AttendanceApiResponse> {
    return this.attendanceApi.scanQRCode(courseId, { code });
  }

  /**
   * Manually add a student to an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @param studentIdInCourse - The course-specific identifier for the student
   */
  addStudent(courseId: string, attendanceId: string, studentIdInCourse: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    
    this.attendanceApi.addStudentManually(courseId, attendanceId, { studentIdInCourse })
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success) {
            // Refresh the attendance topics list to show the updated topic
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to add student:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  /**
   * Delete an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic to delete
   */
  deleteTopic(courseId: string, attendanceId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    
    this.attendanceApi.deleteAttendanceTopic(courseId, attendanceId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success) {
            // Refresh the attendance topics list to remove the deleted topic
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to delete topic:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  /**
   * Remove a student's scan from an attendance topic
   * 
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   * @param scanId - The unique identifier for the scan to remove
   */
  removeScan(courseId: string, attendanceId: string, scanId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    
    this.attendanceApi.removeScan(courseId, attendanceId, scanId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success) {
            // Refresh the attendance topics list to show the updated topic
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to remove scan:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  /**
   * Publish grades for an attendance topic
   *
   * @param courseId - The unique identifier for the course
   * @param attendanceId - The unique identifier for the attendance topic
   */
  publishGrades(courseId: string, attendanceId: string): Observable<AttendanceApiResponse> {
    return this.attendanceApi.publishGrades(courseId, attendanceId);
  }

  /**
   * Clear the current QR code from state
   */
  clearCurrentQRCode(): void {
    this.currentQRCodeSubject.next(null);
  }

  /**
   * Clear the error state
   */
  clearError(): void {
    this.errorSubject.next(null);
  }

  /**
   * Clear all attendance state
   */
  clearState(): void {
    this.attendanceTopicsSubject.next(null);
    this.loadingSubject.next(false);
    this.errorSubject.next(null);
    this.currentQRCodeSubject.next(null);
  }
}
