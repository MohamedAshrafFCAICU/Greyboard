import { Injectable, signal } from '@angular/core';

export interface ToastMessage {
  id: string;
  type: 'success' | 'error' | 'info' | 'warning';
  title?: string;
  message: string;
  duration?: number;
}

@Injectable({
  providedIn: 'root'
})
export class NotificationService {
  readonly toasts = signal<ToastMessage[]>([]);

  show(message: string, type: ToastMessage['type'] = 'info', title?: string, duration = 4000): void {
    const id = Math.random().toString(36).substring(2, 9);
    const toast: ToastMessage = { id, type, title, message, duration };
    this.toasts.update(list => [...list, toast]);

    if (duration > 0) {
      setTimeout(() => this.dismiss(id), duration);
    }
  }

  success(message: string, title?: string, duration = 4000): void {
    this.show(message, 'success', title ?? 'Success', duration);
  }

  error(message: string, title?: string, duration = 6000): void {
    this.show(message, 'error', title ?? 'Error', duration);
  }

  info(message: string, title?: string, duration = 4000): void {
    this.show(message, 'info', title ?? 'Information', duration);
  }

  warning(message: string, title?: string, duration = 5000): void {
    this.show(message, 'warning', title ?? 'Warning', duration);
  }

  dismiss(id: string): void {
    this.toasts.update(list => list.filter(t => t.id !== id));
  }
}
