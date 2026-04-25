import { Injectable } from '@angular/core';
import { Router } from '@angular/router';
import { BehaviorSubject, Observable, map } from 'rxjs';
import { CourseApiService } from '../api/course-api.service';
import { CourseInfo, UserRole } from '../models/course.model';

@Injectable({
  providedIn: 'root'
})
export class CourseStateService {
  private courseSubject = new BehaviorSubject<CourseInfo | null>(null);

  course$: Observable<CourseInfo | null> = this.courseSubject.asObservable();

  userRole$: Observable<UserRole | null> = this.course$.pipe(
    map(course => course?.userRole ?? null)
  );

  constructor(
    private courseApi: CourseApiService,
    private router: Router
  ) {}

  loadCourse(id: string): void {
    this.courseApi.getCourse(id).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.courseSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to load course:', err);
        this.courseSubject.next(null);
      }
    });
  }

  leaveCourse(id: string): void {
    this.courseApi.leaveCourse(id).subscribe({
      next: () => {
        this.clearCourse();
        this.router.navigate(['/courses']);
      },
      error: (err) => {
        console.error('Failed to leave course:', err);
      }
    });
  }

  deleteCourse(id: string): void {
    this.courseApi.deleteCourse(id).subscribe({
      next: () => {
        this.clearCourse();
        this.router.navigate(['/courses']);
      },
      error: (err) => {
        console.error('Failed to delete course:', err);
      }
    });
  }

  updateCourseState(updated: CourseInfo): void {
    this.courseSubject.next(updated);
  }

  clearCourse(): void {
    this.courseSubject.next(null);
  }
}
