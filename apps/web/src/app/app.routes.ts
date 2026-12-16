import { Routes } from '@angular/router';
import { authGuard } from './core/guards/auth.guard';
import { noAuthGuard } from './core/guards/no-auth.guard';
import { adminGuard } from './core/guards/admin.guard';
import { nonAdminGuard } from './core/guards/non-admin.guard';
import { UserLayoutComponent } from './layouts/user-layout/user-layout.component';
import { quizLaunchGuard } from './core/guards/quiz-launch.guard';

export const routes: Routes = [
    { path: '', redirectTo: '/login', pathMatch: 'full' },
    {
        path: 'login',
        canActivate: [noAuthGuard],
        loadComponent: () => import('./features/auth/login/login.component').then(m => m.LoginComponent)
    },
    {
        path: 'desktop-sso',
        loadComponent: () => import('./features/auth/desktop-sso/desktop-sso.component').then(m => m.DesktopSsoComponent)
    },
    {
        path: 'signup',
        canActivate: [noAuthGuard],
        loadComponent: () => import('./features/auth/signup/signup.component').then(m => m.SignupComponent)
    },
    {
        path: 'confirm-email',
        canActivate: [noAuthGuard],
        loadComponent: () => import('./features/auth/confirm-email/confirm-email.component').then(m => m.ConfirmEmailComponent)
    },
    {
        path: 'forgetpass',
        canActivate: [noAuthGuard],
        loadComponent: () => import('./features/auth/forgot-password/forgot-password.component').then(m => m.ForgotPasswordComponent)
    },
    {
        path: 'reset-password',
        canActivate: [noAuthGuard],
        loadComponent: () => import('./features/auth/reset-password/reset-password.component').then(m => m.ResetPasswordComponent)
    },
    {
        path: 'confirm-email-change',
        loadComponent: () => import('./features/user/confirm-email-change/confirm-email-change.component').then(m => m.ConfirmEmailChangeComponent)
    },
    {
        path: 'complete-profile',
        canActivate: [authGuard, nonAdminGuard],
        loadComponent: () => import('./features/user/complete-profile/complete-profile.component').then(m => m.CompleteProfileComponent)
    },
    {
        path: 'courses/:courseId/quizzes/:quizId/take',
        canActivate: [authGuard, nonAdminGuard, quizLaunchGuard],
        loadComponent: () => import('./features/course/tabs/classwork/quizzes/student-quiz/student-quiz.component').then(m => m.StudentQuizComponent)
    },
    {
        path: 'courses/:courseId/live-sessions/:sessionId/room',
        canActivate: [authGuard, nonAdminGuard],
        loadComponent: () => import('./features/course/tabs/live-sessions/live-session-room/live-session-room.component').then(m => m.LiveSessionRoomComponent)
    },
    {
        path: '',
        component: UserLayoutComponent,
        canActivate: [authGuard, nonAdminGuard],
        children: [
            { path: '', redirectTo: 'courses', pathMatch: 'full' },
            {
                path: 'profile',
                loadComponent: () => import('./features/user/profile/profile.component').then(m => m.ProfileComponent)
            },
            {
                path: 'change-email',
                loadComponent: () => import('./features/user/change-email/change-email.component').then(m => m.ChangeEmailComponent)
            },
            {
                path: 'change-password',
                loadComponent: () => import('./features/user/change-password/change-password.component').then(m => m.ChangePasswordComponent)
            },
            {
                path: 'dashboard',
                loadComponent: () => import('./features/user/profile/profile.component').then(m => m.ProfileComponent)
            },
            {
                path: 'courses',
                loadChildren: () => import('./features/course/course.routes').then(m => m.courseRoutes)
            },
            {
                path: 'calendar',
                loadComponent: () => import('./features/calendar/personal-calendar/personal-calendar.component').then(m => m.PersonalCalendarComponent)
            },
        ]
    },
    {
        path: 'admin',
        canActivate: [authGuard, adminGuard],
        loadComponent: () => import('./layouts/admin-layout/admin-layout.component').then(m => m.AdminLayoutComponent),
        children: [
            {
                path: '',
                loadChildren: () => import('./features/admin/admin.routes').then(m => m.adminRoutes)
            }
        ]
    },
    { path: '**', redirectTo: '/login' }
];
