import { Routes } from '@angular/router';
import { noAuthGuard } from './core/guards/no-auth-guard';
import { Signup } from './features/auth/signup/signup';
import { LoginComponent } from './features/auth/login/login.component';
import { ConfirmEmail } from './features/auth/confirm-email/confirm-email';

export const routes: Routes = [
    { path: '', redirectTo: '/login', pathMatch: 'full' },
    { path: 'login', component: LoginComponent, canActivate: [noAuthGuard] },
    { path: 'signup', component: Signup, canActivate: [noAuthGuard] },
    { path: 'confirm-email', component: ConfirmEmail },
];
