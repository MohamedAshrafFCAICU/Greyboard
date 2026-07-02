import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from '../auth/auth-service';
import { map, take } from 'rxjs/operators';

export const noAuthGuard: CanActivateFn = (route, state) => {
  const authService = inject(AuthService);
  const router = inject(Router);

  return authService.currentUser.pipe(
    take(1),
    map(user => {
      if (user) {
        if (user.role === 'Admin') {
          router.navigate(['/admin']);
        } else {
          router.navigate(['/profile']);
        }
        return false;
      }
      return true;
    })
  );
};
