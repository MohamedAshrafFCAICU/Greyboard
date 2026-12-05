import { Component, Input, Output, EventEmitter, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CourseListItemResponse } from '../../models/course.model';
import { environment } from '../../../../../environments/environment';

@Component({
  selector: 'app-course-card',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './course-card.component.html',
  styleUrl: '../course-dashboard.component.css'
})
export class CourseCardComponent {
  @Input() course!: CourseListItemResponse;
  @Output() viewCourse = new EventEmitter<string>();

  getCoverImageUrl(url: string | null): string {
    if (!url) return '';
    if (url.startsWith('http')) return url;
    const cleanUrl = url.replace(/^\/+/, '');
    return `${environment.apiUrl.replace('/api', '')}/${cleanUrl}`;
  }
}
