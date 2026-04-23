import { Component, inject, signal } from '@angular/core';
import { Router, RouterModule, RouterLinkActive } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../core/auth/auth-service';
import { AuthTokenData } from '../../core/auth/auth.model';
import { ProfileService } from '../../features/user/services/profile-service.service';
import { environment } from '../../../environments/environment';

@Component({
  selector: 'app-user-layout',
  standalone: true,
  imports: [CommonModule, RouterModule, RouterLinkActive],
  templateUrl: './user-layout.component.html',
  styleUrl: './user-layout.component.css',
})
export class UserLayoutComponent {
  sidebarCollapsed = signal(false);

  private readonly authService = inject(AuthService);
  private readonly router = inject(Router);
  readonly profileService = inject(ProfileService);

  get currentUser(): AuthTokenData | null {
    let user: AuthTokenData | null = null;
    this.authService.currentUser.subscribe(u => user = u);
    return user;
  }

  get initials(): string {
    const p = this.profileService.currentProfile();
    if (p) return `${p.firstName[0] ?? ''}${p.lastName[0] ?? ''}`.toUpperCase();
    const name = this.currentUser?.userFullName ?? '';
    return name.split(' ').map(n => n[0]).join('').toUpperCase().slice(0, 2);
  }

  get displayName(): string {
    const p = this.profileService.currentProfile();
    return p ? `${p.firstName} ${p.lastName}` : (this.currentUser?.userFullName ?? '');
  }

  get displayTitle(): string {
    return this.profileService.currentProfile()?.title ?? this.currentUser?.role ?? '';
  }

  get topbarPictureUrl(): string | null {
    const url = this.profileService.currentProfile()?.pictureUrl;
    if (!url) return null;
    return url.startsWith('http') ? url : `${environment.apiUrl.replace('/api', '')}/${url}`;
  }

  toggleSidebar(): void {
    this.sidebarCollapsed.update(v => !v);
  }

  logout(): void {
    const refreshToken = localStorage.getItem('refreshToken') ?? sessionStorage.getItem('refreshToken') ?? '';
    this.authService.logout({ refreshToken }).subscribe({
      error: () => this.router.navigate(['/login'])
    });
  }
}
