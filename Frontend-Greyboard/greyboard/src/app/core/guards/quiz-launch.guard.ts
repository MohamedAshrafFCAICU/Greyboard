import { inject } from '@angular/core';
import { CanActivateFn, Router, ActivatedRouteSnapshot } from '@angular/router';

export const quizLaunchGuard: CanActivateFn = (route: ActivatedRouteSnapshot) => {
  const router = inject(Router);
  const quizId = route.paramMap.get('quizId') ?? '';
  const launchKey = `quiz_launch_${quizId}`;
  const usedKey   = `quiz_used_${quizId}`;

  const hasLaunchToken = sessionStorage.getItem(launchKey) === 'true';

  if (hasLaunchToken) {
    sessionStorage.removeItem(launchKey);
    return true;
  }

  router.navigate(['/courses']);
  return false;
};
