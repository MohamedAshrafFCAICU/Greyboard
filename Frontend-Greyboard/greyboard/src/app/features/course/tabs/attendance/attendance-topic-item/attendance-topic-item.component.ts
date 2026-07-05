import {
  Component, Input, Output, EventEmitter, signal, OnChanges, SimpleChanges,
  ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';

import { AttendanceTopic, AttendanceScan } from '../../../models/attendance.model';


@Component({
  selector: 'app-attendance-topic-item',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './attendance-topic-item.component.html',
  styleUrl: './attendance-topic-item.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class AttendanceTopicItemComponent implements OnChanges {

  /** The attendance topic to render. */
  @Input({ required: true }) topic!: AttendanceTopic;

  /** Whether this topic row is currently expanded. Controlled by parent. */
  @Input() isExpanded = false;

  /** When true the instructor action buttons (delete, publish, add student) are shown. */
  @Input() isInstructor = false;

  /** Emitted when the header row is clicked to toggle expansion. */
  @Output() toggleExpand = new EventEmitter<void>();

  /** Emitted when the "Add Student" button is clicked. */
  @Output() addStudent = new EventEmitter<void>();

  /** Emitted when the "Publish Grades" button is clicked. */
  @Output() publishGrades = new EventEmitter<AttendanceTopic>();

  /** Emitted when the delete-topic icon is clicked. */
  @Output() deleteTopic = new EventEmitter<AttendanceTopic>();

  /** Emitted when the remove-scan (×) button is clicked for a student row. */
  @Output() removeScan = new EventEmitter<{ topicId: string; scanId: string }>();


  onHeaderClick(): void {
    this.toggleExpand.emit();
  }


  onAddStudent(event: Event): void {
    event.stopPropagation();
    this.addStudent.emit();
  }

  onPublishGrades(event: Event): void {
    event.stopPropagation();
    this.publishGrades.emit(this.topic);
  }

  onDeleteTopic(event: Event): void {
    event.stopPropagation();
    this.deleteTopic.emit(this.topic);
  }

  onRemoveScan(scan: AttendanceScan, event: Event): void {
    event.stopPropagation();
    this.removeScan.emit({ topicId: this.topic.id, scanId: scan.scanId });
  }


  // Returns up to two uppercase initials from a full name.
  getInitials(fullName: string): string {
    if (!fullName) return '?';
    return fullName
      .split(' ')
      .slice(0, 2)
      .map(n => n[0]?.toUpperCase() ?? '')
      .join('');
  }

  ngOnChanges(_changes: SimpleChanges): void {
    // intentionally left blank – parent drives all state via inputs
  }
}
