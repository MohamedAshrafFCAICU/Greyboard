import {
  Component, inject, OnInit, signal, ChangeDetectorRef, ChangeDetectionStrategy
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { AdminStateService } from '../services/admin-state.service';
import {
  AdminDashboardData, AdminStorageData
} from '../models/admin.models';

@Component({
  selector: 'app-dashboard-analytics',
  standalone: true,
  imports: [CommonModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './dashboard-analytics.component.html',
  styleUrl: './dashboard-analytics.component.css'
})
export class DashboardAnalyticsComponent implements OnInit {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);

  dashboard: AdminDashboardData | null = null;
  storage: AdminStorageData | null = null;
  loading = false;
  storageExpanded = signal(false);

  ngOnInit(): void {
    this.state.loading$.subscribe(l => {
      this.loading = l;
      this.cdr.markForCheck();
    });

    this.state.dashboard$.subscribe(d => {
      this.dashboard = d;
      this.cdr.markForCheck();
    });

    this.state.storage$.subscribe(s => {
      this.storage = s;
      this.cdr.markForCheck();
    });

    this.state.loadDashboard();
    this.state.loadStorageBreakdown();
  }

  // ── Other helpers ─────────────────────────────────────────────────────────

  get activeSessionsPct(): number {
    if (!this.dashboard?.totalUsers) return 0;
    return Math.round((this.dashboard.activeSessionsCount / this.dashboard.totalUsers) * 100);
  }

  toggleStorage(): void { this.storageExpanded.update(v => !v); }

  formatBytes(bytes: number): string {
    if (!bytes) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    const i = Math.floor(Math.log(bytes) / Math.log(1024));
    const val = bytes / Math.pow(1024, i);
    return `${Number.isInteger(val) ? val : val.toFixed(2)} ${units[i]}`;
  }
}
