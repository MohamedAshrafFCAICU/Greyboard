import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { AuthService } from '../auth/auth-service';
import { map, take } from 'rxjs/operators';

export const nonAdminGuard: CanActivateFn = () => {
  const authService = inject(AuthService);
  const router = inject(Router);

  return authService.currentUser.pipe(
    take(1),
    map(user => {
      if (user) {
        if (user.role !== 'Admin') {
          return true;
        }
        router.navigate(['/admin']);
        return false;
      }
      router.navigate(['/login']);
      return false;
    })
  );
};
