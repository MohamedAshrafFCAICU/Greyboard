import { Component, Input } from '@angular/core';
import { CommonModule } from '@angular/common';
import { AttendanceTopic } from '../../../models/attendance.model';
import { ChangeDetectionStrategy } from '@angular/core';

/**
 * Displays a single attendance topic in the student view.
 * Shows topic name, total points, and attendance status.
 * Does NOT expose other students' data — the scans array is
 * intentionally not rendered here (Requirement 7.5).
 */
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

  /**
   * Returns true when the student has an attendance record for this topic.
   * The backend only returns the current student's own scans, so a non-empty
   * scans array means the student has attended (Requirement 7.3 / 7.4).
   */
  get hasAttended(): boolean {
    return this.topic.scans.length > 0;
  }
}
