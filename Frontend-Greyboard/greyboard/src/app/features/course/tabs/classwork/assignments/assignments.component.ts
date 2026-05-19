import { Component, Input, Output, EventEmitter, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { BehaviorSubject } from 'rxjs';

interface Assignment {
  id: string;
  title: string;
  dueDate: string;
  totalPoints: number;
  status: string;
}

@Component({
  selector: 'app-assignments',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './assignments.component.html',
  styleUrl: './assignments.component.css'
})
export class AssignmentsComponent implements OnInit {
  @Input() courseId = '';
  @Output() countChange = new EventEmitter<number>();

  private readonly loadingSubject = new BehaviorSubject<boolean>(false);
  private readonly errorSubject = new BehaviorSubject<string | null>(null);
  private readonly assignmentsSubject = new BehaviorSubject<Assignment[]>([]);

  readonly loading$ = this.loadingSubject.asObservable();
  readonly error$ = this.errorSubject.asObservable();
  readonly assignments$ = this.assignmentsSubject.asObservable();

  ngOnInit(): void {
    // Stubbed: assignments API not ready yet
    this.assignmentsSubject.next([]);
    this.countChange.emit(0);
  }
}
