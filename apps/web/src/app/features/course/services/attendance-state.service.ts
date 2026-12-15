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


@Injectable({
  providedIn: 'root'
})
export class AttendanceStateService {

  private readonly attendanceApi = inject(AttendanceApiService);

  private attendanceTopicsSubject = new BehaviorSubject<AttendanceTopic[] | null>(null);
  attendanceTopics$: Observable<AttendanceTopic[] | null> = this.attendanceTopicsSubject.asObservable();

  private loadingSubject = new BehaviorSubject<boolean>(false);
  loading$: Observable<boolean> = this.loadingSubject.asObservable();

  private errorSubject = new BehaviorSubject<string | null>(null);
  error$: Observable<string | null> = this.errorSubject.asObservable();

  private currentQRCodeSubject = new BehaviorSubject<QRCodeGenerationResponse | null>(null);
  currentQRCode$: Observable<QRCodeGenerationResponse | null> = this.currentQRCodeSubject.asObservable();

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


  generateQRCode(courseId: string, request: GenerateQRCodeRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);

    this.attendanceApi.generateQRCode(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success && response.data) {
            this.currentQRCodeSubject.next(response.data);
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to generate QR code:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  scanQRCode(courseId: string, code: string): Observable<AttendanceApiResponse> {
    return this.attendanceApi.scanQRCode(courseId, { code });
  }


  addStudent(courseId: string, attendanceId: string, studentIdInCourse: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);

    this.attendanceApi.addStudentManually(courseId, attendanceId, { studentIdInCourse })
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success) {
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to add student:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }

  deleteTopic(courseId: string, attendanceId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);

    this.attendanceApi.deleteAttendanceTopic(courseId, attendanceId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (response) => {
          if (response.success) {
            this.loadAttendanceTopics(courseId);
          }
        },
        error: (err) => {
          console.error('Failed to delete topic:', err);
          this.errorSubject.next(extractAttendanceError(err));
        }
      });
  }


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


  publishGrades(courseId: string, attendanceId: string): Observable<AttendanceApiResponse> {
    return this.attendanceApi.publishGrades(courseId, attendanceId);
  }

  markTopicPublished(attendanceId: string): void {
    const current = this.attendanceTopicsSubject.value;
    if (!current) return;
    this.attendanceTopicsSubject.next(
      current.map(t => (t.id === attendanceId ? { ...t, isPublished: true } : t))
    );
  }

  clearCurrentQRCode(): void {
    this.currentQRCodeSubject.next(null);
  }

  clearError(): void {
    this.errorSubject.next(null);
  }

  clearState(): void {
    this.attendanceTopicsSubject.next(null);
    this.loadingSubject.next(false);
    this.errorSubject.next(null);
    this.currentQRCodeSubject.next(null);
  }
}
