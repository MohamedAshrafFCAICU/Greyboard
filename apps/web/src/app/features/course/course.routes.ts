import { Routes } from '@angular/router';

export const courseRoutes: Routes = [
  {
    path: '',
    loadComponent: () => import('./course-dashboard/course-dashboard.component').then(m => m.CourseDashboardComponent)
  },
  {
    path: 'archived',
    loadComponent: () => import('./archived-course-dashboard/archived-course-dashboard.component').then(m => m.ArchivedCourseDashboardComponent)
  },
  {
    path: ':id',
    loadComponent: () => import('./course-page/course-page.component').then(m => m.CoursePageComponent),
    children: [
      { path: '', redirectTo: 'announcements', pathMatch: 'full' },
      {
        path: 'announcements',
        loadComponent: () => import('./tabs/announcements/announcements.component').then(m => m.AnnouncementsComponent)
      },
      {
        path: 'classwork',
        loadComponent: () => import('./tabs/classwork/classwork.component').then(m => m.ClassworkComponent)
      },
      {
        path: 'classwork/quizzes/:quizId/submissions',
        loadComponent: () => import('./tabs/classwork/quizzes/show-submissions/show-submissions.component').then(m => m.ShowSubmissionsComponent)
      },
      {
        path: 'assignments/:assignmentId/submissions',
        loadComponent: () => import('./tabs/classwork/assignments/show-submissions/show-submissions.component').then(m => m.AssignmentShowSubmissionsComponent)
      },
      {
        path: 'content',
        loadComponent: () => import('./tabs/content/content.component').then(m => m.ContentComponent)
      },
      {
        path: 'people',
        loadComponent: () => import('./tabs/people/people.component').then(m => m.PeopleComponent)
      },
      {
        path: 'calendar',
        loadComponent: () => import('./tabs/calendar/calendar.component').then(m => m.CalendarComponent)
      },
      {
        path: 'grades',
        loadComponent: () => import('./tabs/grades/grades.component').then(m => m.GradesComponent)
      },
      {
        path: 'attendance',
        loadComponent: () => import('./tabs/attendance/attendance.component').then(m => m.AttendanceComponent)
      },
      {
        path: 'live-sessions',
        loadComponent: () => import('./tabs/live-sessions/live-sessions.component').then(m => m.LiveSessionsComponent)
      }
    ]
  }
];
