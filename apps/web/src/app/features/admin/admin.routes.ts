import { Routes } from '@angular/router';
import { AdminPageComponent } from './admin-page/admin-page.component';

export const adminRoutes: Routes = [
  {
    path: '',
    component: AdminPageComponent,
    children: [
      {
        path: '',
        redirectTo: 'activity-logs',
        pathMatch: 'full'
      },
      {
        path: 'activity-logs',
        loadComponent: () => import('./tabs/activity-logs/activity-logs.component').then(m => m.ActivityLogsComponent)
      },
      {
        path: 'user-management',
        loadComponent: () => import('./tabs/user-management/user-management.component').then(m => m.UserManagementComponent)
      },
      {
        path: 'course-oversight',
        loadComponent: () => import('./tabs/course-oversight/course-oversight.component').then(m => m.CourseOversightComponent)
      },
      {
        path: 'system-announcements',
        loadComponent: () => import('./tabs/system-announcement/system-announcement.component').then(m => m.SystemAnnouncementComponent)
      }
    ]
  }
];
