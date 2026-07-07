import { Component, Input } from '@angular/core';
import { CommonModule } from '@angular/common';
import { AttendanceTopic } from '../../../models/attendance.model';
import { ChangeDetectionStrategy } from '@angular/core';

@Component({
  selector: 'app-student-topic-card',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './student-topic-card.component.html',
  styleUrl: './student-topic-card.component.css',
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class StudentTopicCardComponent {
  /** The attendance topic to display. */
  @Input({ required: true }) topic!: AttendanceTopic;


  get hasAttended(): boolean {
    return this.topic.scans.length > 0;
  }
}
