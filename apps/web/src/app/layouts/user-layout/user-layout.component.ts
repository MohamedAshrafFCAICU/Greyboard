import { Component, inject, OnInit, signal, ChangeDetectionStrategy } from '@angular/core';
import { Router, RouterModule, RouterLinkActive } from '@angular/router';
import { CommonModule } from '@angular/common';
import { AuthService } from '../../core/auth/auth.service';
import { AuthTokenData } from '../../core/auth/auth.model';
import { ProfileService } from '../../features/user/services/profile.service';
import { environment } from '../../../environments/environment';
import { NotificationStateService } from '../../features/notifications/services/notification-state.service';
import { NotificationPopupComponent } from '../../features/notifications/notification-popup/notification-popup.component';

@Component({
  selector: 'app-user-layout',
  standalone: true,
  imports: [CommonModule, RouterModule, RouterLinkActive, NotificationPopupComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './user-layout.component.html',
  styleUrl: './user-layout.component.css',
})
export class UserLayoutComponent implements OnInit {
  sidebarCollapsed = signal(false);
  showNotifications = signal(false);

  private readonly authService = inject(AuthService);
  private readonly router = inject(Router);
  readonly profileService = inject(ProfileService);
  readonly notificationState = inject(NotificationStateService);

  hasUnread = false;

  ngOnInit(): void {
    this.notificationState.loadInitial();
    this.notificationState.hasUnread$.subscribe(val => this.hasUnread = val);
    
    // Always fetch profile info on init to sync topbar profile info
    this.profileService.getProfile().subscribe({
      error: (err) => console.error('[UserLayoutComponent] Failed to load user profile on init:', err)
    });
  }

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
    if (url.startsWith('http')) return url;
    const cleanUrl = url.replace(/^\/+/, '');
    return `${environment.apiUrl.replace('/api', '')}/${cleanUrl}`;
  }

  toggleSidebar(): void {
    this.sidebarCollapsed.update(v => !v);
  }

  closeSidebarOnMobile(): void {
    if (window.innerWidth <= 768) {
      this.sidebarCollapsed.set(false);
    }
  }

  toggleNotifications(): void {
    this.showNotifications.update(v => !v);
  }

  closeNotifications(): void {
    this.showNotifications.set(false);
  }

  logout(): void {
    const refreshToken = localStorage.getItem('refreshToken') ?? sessionStorage.getItem('refreshToken') ?? '';
    this.authService.logout({ refreshToken }).subscribe({
      error: () => this.router.navigate(['/login'])
    });
  }
}
