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

  @Input({ required: true }) topic!: AttendanceTopic;

  @Input() isExpanded = false;

  @Input() isInstructor = false;

  @Output() toggleExpand = new EventEmitter<void>();

  @Output() addStudent = new EventEmitter<void>();

  @Output() publishGrades = new EventEmitter<AttendanceTopic>();

  @Output() deleteTopic = new EventEmitter<AttendanceTopic>();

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
