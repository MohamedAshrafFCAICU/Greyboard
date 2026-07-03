import { Component, inject, OnInit, OnDestroy, ViewChild, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { AssignmentsComponent } from './assignments/assignments.component';
import { QuizzesComponent } from './quizzes/quizzes.component';
import { CourseStateService } from '../../services/course-state.service';
import { UserRole } from '../../models/course.model';

@Component({
  selector: 'app-classwork',
  standalone: true,
  imports: [CommonModule, AssignmentsComponent, QuizzesComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './classwork.component.html',
  styleUrl: './classwork.component.css'
})
export class ClassworkComponent implements OnInit, OnDestroy {
  private readonly route       = inject(ActivatedRoute);
  private readonly courseState = inject(CourseStateService);
  private readonly cdr         = inject(ChangeDetectorRef);
  private readonly destroy$    = new Subject<void>();

  @ViewChild(QuizzesComponent)     quizzesRef?:     QuizzesComponent;
  @ViewChild(AssignmentsComponent) assignmentsRef?: AssignmentsComponent;

  courseId = '';
  assignmentsOpen = true;
  quizzesOpen = true;
  assignmentsCount: number | null = null;
  quizzesCount: number | null = null;
  userRole = signal<UserRole | null>(null);

  get isCreatorOrInstructor(): boolean {
    return this.userRole() === 'Creator' || this.userRole() === 'Instructor';
  }

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') ?? '';
    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
  }

  toggleAssignments(): void {
    this.assignmentsOpen = !this.assignmentsOpen;
  }

  toggleQuizzes(): void {
    this.quizzesOpen = !this.quizzesOpen;
  }

  openNewAssignmentModal(): void {
    if (!this.assignmentsOpen) {
      this.assignmentsOpen = true;
      setTimeout(() => { this.assignmentsRef?.openCreateModal(); this.cdr.markForCheck(); }, 0);
    } else {
      this.assignmentsRef?.openCreateModal();
    }
  }

  openNewQuizModal(): void {
    if (!this.quizzesOpen) {
      this.quizzesOpen = true;
      setTimeout(() => { this.quizzesRef?.openCreateModal(); this.cdr.markForCheck(); }, 0);
    } else {
      this.quizzesRef?.openCreateModal();
    }
  }
}
