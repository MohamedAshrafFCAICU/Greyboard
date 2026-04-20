import { Routes } from '@angular/router';
import { authGuard } from './core/guards/auth-guard';
import { noAuthGuard } from './core/guards/no-auth-guard';
import { Signup } from './features/auth/signup/signup';
import { LoginComponent } from './features/auth/login/login.component';
import { ConfirmEmail } from './features/auth/confirm-email/confirm-email';
import { ForgotPasswordComponent } from './features/auth/forgot-password/forgot-password.component';
import { ResetPasswordComponent } from './features/auth/reset-password/reset-password.component';
import { UserLayoutComponent } from './layouts/user-layout/user-layout.component';
import { ProfileComponent } from './features/user/profile/profile.component';

export const routes: Routes = [
    { path: '', redirectTo: '/login', pathMatch: 'full' },
    { path: 'login',          component: LoginComponent,          canActivate: [noAuthGuard] },
    { path: 'signup',         component: Signup,                  canActivate: [noAuthGuard] },
    { path: 'confirm-email',  component: ConfirmEmail,            canActivate: [noAuthGuard] },
    { path: 'forgetpass',     component: ForgotPasswordComponent, canActivate: [noAuthGuard] },
    { path: 'reset-password', component: ResetPasswordComponent,  canActivate: [noAuthGuard] },
    {
        path: '',
        component: UserLayoutComponent,
        canActivate: [authGuard],
        children: [
            { path: '', redirectTo: 'profile', pathMatch: 'full' },
            { path: 'profile', component: ProfileComponent },
        ]
    },
    { path: '**', redirectTo: '/login' }
];
