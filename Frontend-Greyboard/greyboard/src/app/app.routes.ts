import { Routes } from '@angular/router';
import { authGuard } from './core/guards/auth-guard';
import { noAuthGuard } from './core/guards/no-auth-guard';
import { adminGuard } from './core/guards/admin-guard';
import { nonAdminGuard } from './core/guards/non-admin-guard';
import { Signup } from './features/auth/signup/signup';
import { LoginComponent } from './features/auth/login/login.component';
import { ConfirmEmail } from './features/auth/confirm-email/confirm-email';
import { ForgotPasswordComponent } from './features/auth/forgot-password/forgot-password.component';
import { ResetPasswordComponent } from './features/auth/reset-password/reset-password.component';
import { UserLayoutComponent } from './layouts/user-layout/user-layout.component';
import { AdminLayoutComponent } from './layouts/admin-layout/admin-layout.component';
import { quizLaunchGuard } from './core/guards/quiz-launch-guard';
import { ProfileComponent } from './features/user/profile/profile.component';
import { ChangeEmailComponent } from './features/user/change-email/change-email.component';
import { ChangePasswordComponent } from './features/user/change-password/change-password.component';
import { ConfirmEmailChangeComponent } from './features/user/confirm-email-change/confirm-email-change.component';
import { CompleteProfileComponent } from './features/user/complete-profile/complete-profile.component';

export const routes: Routes = [
    { path: '', redirectTo: '/login', pathMatch: 'full' },
    { path: 'login',          component: LoginComponent,          canActivate: [noAuthGuard] },
    { path: 'signup',         component: Signup,                  canActivate: [noAuthGuard] },
    { path: 'confirm-email',  component: ConfirmEmail,            canActivate: [noAuthGuard] },
    { path: 'forgetpass',     component: ForgotPasswordComponent, canActivate: [noAuthGuard] },
    { path: 'reset-password', component: ResetPasswordComponent,  canActivate: [noAuthGuard] },
    { path: 'confirm-email-change', component: ConfirmEmailChangeComponent },
    { path: 'complete-profile', component: CompleteProfileComponent, canActivate: [authGuard, nonAdminGuard] },
    {
        path: 'courses/:courseId/quizzes/:quizId/take',
        canActivate: [authGuard, nonAdminGuard, quizLaunchGuard],
        loadComponent: () => import('./features/course/tabs/classwork/quizzes/student-quiz/student-quiz.component').then(m => m.StudentQuizComponent)
    },
    {
        path: '',
        component: UserLayoutComponent,
        canActivate: [authGuard, nonAdminGuard],
        children: [
            { path: '', redirectTo: 'profile', pathMatch: 'full' },
            { path: 'profile',          component: ProfileComponent },
            { path: 'change-email',     component: ChangeEmailComponent },
            { path: 'change-password',  component: ChangePasswordComponent },
            { path: 'dashboard',        component: ProfileComponent },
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
        component: AdminLayoutComponent,
        canActivate: [authGuard, adminGuard],
        children: [
            {
                path: '',
                loadChildren: () => import('./features/admin/admin.routes').then(m => m.adminRoutes)
            }
        ]
    },
    { path: '**', redirectTo: '/login' }
];
