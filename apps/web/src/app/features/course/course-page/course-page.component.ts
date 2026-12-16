import { Component, inject, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, RouterModule } from '@angular/router';
import { CourseStateService } from '../services/course-state.service';
import { CourseHeaderComponent } from '../course-header/course-header.component';
import { Observable } from 'rxjs';
import { CourseInfo, UserRole } from '../models/course.model';

@Component({
  selector: 'app-course-page',
  standalone: true,
  imports: [CommonModule, RouterModule, CourseHeaderComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './course-page.component.html',
  styleUrl: './course-page.component.css'
})
export class CoursePageComponent implements OnInit {
  private readonly route = inject(ActivatedRoute);
  private readonly courseState = inject(CourseStateService);

  readonly userRole$: Observable<UserRole | null> = this.courseState.userRole$;
  readonly course$: Observable<CourseInfo | null> = this.courseState.course$;
  readonly courseLoadError$ = this.courseState.courseLoadError$;

  ngOnInit(): void {
    const courseId = this.route.snapshot.paramMap.get('id');
    if (courseId) {
      this.courseState.loadCourse(courseId);
    }
  }
}
