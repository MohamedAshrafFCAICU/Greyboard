import { Component, inject, OnInit, ViewChild } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { AssignmentsComponent } from './assignments/assignments.component';
import { QuizzesComponent } from './quizzes/quizzes.component';

@Component({
  selector: 'app-classwork',
  standalone: true,
  imports: [CommonModule, AssignmentsComponent, QuizzesComponent],
  templateUrl: './classwork.component.html',
  styleUrl: './classwork.component.css'
})
export class ClassworkComponent implements OnInit {
  private readonly route = inject(ActivatedRoute);

  @ViewChild(QuizzesComponent) quizzesRef?: QuizzesComponent;

  courseId = '';
  assignmentsOpen = false;
  quizzesOpen = false;
  assignmentsCount: number | null = null;
  quizzesCount: number | null = null;

  ngOnInit(): void {
    this.courseId = this.route.parent?.snapshot.paramMap.get('id') ?? '';
  }

  toggleAssignments(): void {
    this.assignmentsOpen = !this.assignmentsOpen;
  }

  toggleQuizzes(): void {
    this.quizzesOpen = !this.quizzesOpen;
  }

  openNewQuizModal(): void {
    if (!this.quizzesOpen) {
      this.quizzesOpen = true;
      setTimeout(() => this.quizzesRef?.openCreateModal(), 0);
    } else {
      this.quizzesRef?.openCreateModal();
    }
  }
}
