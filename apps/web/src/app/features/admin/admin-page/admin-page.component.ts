import { Component, signal, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { DashboardAnalyticsComponent } from '../dashboard-analytics/dashboard-analytics.component';
import { ActivityLogsComponent } from '../tabs/activity-logs/activity-logs.component';
import { UserManagementComponent } from '../tabs/user-management/user-management.component';
import { CourseOversightComponent } from '../tabs/course-oversight/course-oversight.component';
import { SystemAnnouncementComponent } from '../tabs/system-announcement/system-announcement.component';

type AdminTab = 'activity-logs' | 'user-management' | 'course-oversight' | 'system-announcements';

@Component({
  selector: 'app-admin-page',
  standalone: true,
  imports: [
    CommonModule,
    DashboardAnalyticsComponent,
    ActivityLogsComponent,
    UserManagementComponent,
    CourseOversightComponent,
    SystemAnnouncementComponent,
  ],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './admin-page.component.html',
  styleUrl: './admin-page.component.css'
})
export class AdminPageComponent {
  activeTab = signal<AdminTab>('activity-logs');

  tabs: { id: AdminTab; label: string }[] = [
    { id: 'activity-logs', label: 'Activity Logs' },
    { id: 'user-management', label: 'User Management' },
    { id: 'course-oversight', label: 'Course Oversight' },
    { id: 'system-announcements', label: 'System Announcements' },
  ];

  setTab(tab: AdminTab): void {
    this.activeTab.set(tab);
  }
}
