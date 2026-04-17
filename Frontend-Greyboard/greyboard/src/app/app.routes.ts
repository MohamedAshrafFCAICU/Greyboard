import { Routes } from '@angular/router';
import { noAuthGuard } from './core/guards/no-auth-guard';
import { Signup } from './features/auth/signup/signup';
import { ConfirmEmail } from './features/auth/confirm-email/confirm-email';

export const routes: Routes = [
    { path: '', component: Signup, canActivate: [noAuthGuard] },
    { path: 'signup', component: Signup, canActivate: [noAuthGuard] },
    { path: 'confirm-email', component: ConfirmEmail },
];
