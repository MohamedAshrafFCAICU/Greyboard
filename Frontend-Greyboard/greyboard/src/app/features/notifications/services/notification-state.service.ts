import { Injectable, inject } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { NotificationApiService } from '../api/notification-api.service';
import { NotificationResponse } from '../models/notification.model';

@Injectable({
  providedIn: 'root'
})
export class NotificationStateService {
  private readonly notificationApi = inject(NotificationApiService);

  private notificationsSubject = new BehaviorSubject<NotificationResponse[]>([]);
  private loadingSubject = new BehaviorSubject<boolean>(false);
  private hasUnreadSubject = new BehaviorSubject<boolean>(false);
  private allLoadedSubject = new BehaviorSubject<boolean>(false);

  notifications$: Observable<NotificationResponse[]> = this.notificationsSubject.asObservable();
  loading$: Observable<boolean> = this.loadingSubject.asObservable();
  hasUnread$: Observable<boolean> = this.hasUnreadSubject.asObservable();
  allLoaded$: Observable<boolean> = this.allLoadedSubject.asObservable();

  private currentTop = 5;
  private readonly batchSize = 5;

  loadInitial(): void {
    this.currentTop = this.batchSize;
    this.allLoadedSubject.next(false);
    this.fetchNotifications(this.currentTop, true);
  }

  loadMore(): void {
    if (this.loadingSubject.value || this.allLoadedSubject.value) return;

    this.currentTop += this.batchSize;
    this.fetchNotifications(this.currentTop, false);
  }

  markAsRead(notificationId: string): void {
    this.notificationApi.markAsRead(notificationId).subscribe({
      next: () => {
        const updated = this.notificationsSubject.value.map(n =>
          n.id === notificationId ? { ...n, isRead: true } : n
        );
        this.notificationsSubject.next(updated);
        this.recomputeUnread(updated);
      },
      error: (err) => {
        console.error('Failed to mark notification as read:', err);
      }
    });
  }

  private fetchNotifications(top: number, isInitial: boolean): void {
    this.loadingSubject.next(true);

    this.notificationApi.getTopNotifications(top).subscribe({
      next: (response) => {
        if ((response.success || response.isSuccess) && response.data) {
          const newList = response.data;

          if (!isInitial) {
            // If API returned same count as before, we've loaded everything
            const prevCount = this.notificationsSubject.value.length;
            if (newList.length <= prevCount) {
              this.allLoadedSubject.next(true);
            }
          }

          this.notificationsSubject.next(newList);
          this.recomputeUnread(newList);
        }
        this.loadingSubject.next(false);
      },
      error: (err) => {
        console.error('Failed to load notifications:', err);
        this.loadingSubject.next(false);
      }
    });
  }

  refreshSilent(): void {
    this.notificationApi.getTopNotifications(this.currentTop).subscribe({
      next: (response) => {
        if ((response.success || response.isSuccess) && response.data) {
          const newList = response.data;
          this.notificationsSubject.next(newList);
          this.recomputeUnread(newList);
        }
      }
    });
  }

  private recomputeUnread(notifications: NotificationResponse[]): void {
    this.hasUnreadSubject.next(notifications.some(n => !n.isRead));
  }
}
