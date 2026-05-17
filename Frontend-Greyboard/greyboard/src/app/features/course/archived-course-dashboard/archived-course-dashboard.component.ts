import { Component, inject, OnInit, OnDestroy, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { Router } from '@angular/router';
import { Subject, debounceTime, distinctUntilChanged, takeUntil } from 'rxjs';
import { CourseStateService } from '../services/course-state.service';
import { CourseListItemResponse } from '../models/course.model';

@Component({
  selector: 'app-archived-course-dashboard',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './archived-course-dashboard.component.html',
  styleUrl: './archived-course-dashboard.component.css'
})
export class ArchivedCourseDashboardComponent implements OnInit, OnDestroy {
  private readonly courseState = inject(CourseStateService);
  private readonly router = inject(Router);

  archivedCourses = signal<CourseListItemResponse[]>([]);
  isLoading = signal(true);
  hasError = signal(false);

  private searchSubject = new Subject<string>();
  private destroy$ = new Subject<void>();

  ngOnInit(): void {
    this.courseState.archivedCourses$.pipe(takeUntil(this.destroy$)).subscribe(courses => {
      this.archivedCourses.set(courses);
      if (this.isLoading()) this.isLoading.set(false);
    });

    this.searchSubject.pipe(
      debounceTime(350),
      distinctUntilChanged(),
      takeUntil(this.destroy$)
    ).subscribe(query => {
      this.isLoading.set(true);
      this.hasError.set(false);
      this.courseState.loadArchivedCourses(query.trim() ? { search: query.trim() } : undefined);
    });

    this.loadCourses();
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  loadCourses(): void {
    this.isLoading.set(true);
    this.hasError.set(false);
    this.courseState.loadArchivedCourses();
  }

  onSearch(event: Event): void {
    const q = (event.target as HTMLInputElement).value;
    this.searchSubject.next(q);
  }

  navigateToCourse(courseId: string): void {
    this.router.navigate(['/courses', courseId]);
  }
}
