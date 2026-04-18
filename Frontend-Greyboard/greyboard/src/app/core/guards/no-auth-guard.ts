import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from '../auth/auth-service';
import { map, take } from 'rxjs/operators';

export const noAuthGuard: CanActivateFn = (route, state) => {
  const authService = inject(AuthService);
  const router = inject(Router);

  return authService.isAuthenticated.pipe(
    take(1), // take the latest value and complete
    map(isAuthenticated => {
      if (isAuthenticated && (state.url === '/auth/login' || state.url === '/auth/signup' || state.url === '/auth/forgetpass')) {
        router.navigate(['/dashboard']); // redirect to dashboard if authenticated and trying to access login/signup/forgot password
        return false;
      }
      return true;
    })
  );
};
