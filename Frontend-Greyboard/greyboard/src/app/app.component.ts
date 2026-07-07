import { Component, HostListener, inject, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { environment } from '../environments/environment';
import { AutoRefreshService } from './core/services/auto-refresh.service';

import { ToastComponent } from './shared/components/toast/toast.component';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, ToastComponent],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './app.component.html',
  styleUrl: './app.component.css'
})
export class AppComponent implements OnInit {
  protected readonly title = 'Greyboard';
  private readonly autoRefresh = inject(AutoRefreshService);

  ngOnInit(): void {
    this.autoRefresh.start();
  }

  // Fires when the user closes the tab/browser — only when session storage was used (no remember me)
  @HostListener('window:beforeunload')
  onBeforeUnload(): void {
    const refreshToken = sessionStorage.getItem('refreshToken');
    if (refreshToken) {
      // sendBeacon ensures the request completes even as the page unloads
      const url = `${environment.apiUrl}/auth/logout`;
      const payload = JSON.stringify({ refreshToken });
      navigator.sendBeacon(url, new Blob([payload], { type: 'application/json' }));
    }
  }
}
