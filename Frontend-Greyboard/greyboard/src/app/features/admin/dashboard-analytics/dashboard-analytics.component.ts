import {
  Component, inject, OnInit, OnDestroy, signal,
  ViewChild, ElementRef, AfterViewInit, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { Chart, registerables } from 'chart.js';
import { AdminStateService } from '../services/admin-state.service';
import {
  AdminDashboardData, AdminStorageData,
  RegistrationTrendItem, TopCourseByEnrollment
} from '../models/admin.models';

Chart.register(...registerables);

// Minimum meaningful data points required to render a chart
const MIN_CHART_POINTS = 2;
// How many top courses to show
const TOP_COURSES_LIMIT = 5;
// How many days to pad the trend window to
const TREND_WINDOW_DAYS = 7;

@Component({
  selector: 'app-dashboard-analytics',
  standalone: true,
  imports: [CommonModule],
  templateUrl: './dashboard-analytics.component.html',
  styleUrl: './dashboard-analytics.component.css'
})
export class DashboardAnalyticsComponent implements OnInit, AfterViewInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);

  @ViewChild('trendCanvas') trendCanvasRef!: ElementRef<HTMLCanvasElement>;
  @ViewChild('barCanvas') barCanvasRef!: ElementRef<HTMLCanvasElement>;

  dashboard: AdminDashboardData | null = null;
  storage: AdminStorageData | null = null;
  loading = false;
  storageExpanded = signal(false);

  private trendChart: Chart | null = null;
  private barChart: Chart | null = null;
  private chartsReady = false;

  // ── Template helpers ──────────────────────────────────────────────────────

  /** Raw trend data from backend */
  get trendChartData(): RegistrationTrendItem[] {
    return this.dashboard?.userRegistrationTrend ?? [];
  }

  /**
   * Padded trend data: ensures at least TREND_WINDOW_DAYS entries ending today,
   * back-filling missing dates with count = 0.
   */
  get paddedTrendData(): RegistrationTrendItem[] {
    const raw = this.trendChartData;
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    // Build a lookup of existing counts by date string (YYYY-MM-DD)
    const countByDate = new Map<string, number>();
    for (const item of raw) {
      const key = item.date.slice(0, 10);
      countByDate.set(key, item.count);
    }

    // Determine window: last TREND_WINDOW_DAYS days ending today
    const result: RegistrationTrendItem[] = [];
    for (let i = TREND_WINDOW_DAYS - 1; i >= 0; i--) {
      const d = new Date(today);
      d.setDate(d.getDate() - i);
      const key = d.toISOString().slice(0, 10);
      result.push({ date: key, count: countByDate.get(key) ?? 0 });
    }
    return result;
  }

  /** True if there are enough meaningful (non-zero) trend points to show a chart */
  get hasTrendData(): boolean {
    return this.trendChartData.filter(t => t.count > 0).length >= 1;
  }

  /** Top-5 courses sorted descending by enrollment, excluding zero-enrollment */
  get top5Courses(): TopCourseByEnrollment[] {
    const raw = this.dashboard?.topCoursesByEnrollment ?? [];
    return [...raw]
      .sort((a, b) => b.enrollmentCount - a.enrollmentCount)
      .slice(0, TOP_COURSES_LIMIT);
  }

  /** True if there is at least one course with enrollments */
  get hasBarData(): boolean {
    return this.top5Courses.some(c => c.enrollmentCount > 0);
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  ngOnInit(): void {
    this.state.loading$.subscribe(l => this.loading = l);

    this.state.dashboard$.subscribe(d => {
      this.dashboard = d;
      this.cdr.detectChanges();
      if (d && this.chartsReady) this.renderCharts();
    });

    this.state.storage$.subscribe(s => this.storage = s);

    this.state.loadDashboard();
    this.state.loadStorageBreakdown();
  }

  ngAfterViewInit(): void {
    this.chartsReady = true;
    if (this.dashboard) this.renderCharts();
  }

  ngOnDestroy(): void {
    this.trendChart?.destroy();
    this.barChart?.destroy();
  }

  // ── Chart rendering ───────────────────────────────────────────────────────

  private renderCharts(): void {
    setTimeout(() => {
      this.renderTrendChart();
      this.renderBarChart();
    }, 0);
  }

  private renderTrendChart(): void {
    const canvas = this.trendCanvasRef?.nativeElement;
    if (!canvas) return;

    this.trendChart?.destroy();

    const data = this.paddedTrendData;
    const labels = data.map(t => {
      const d = new Date(t.date);
      return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
    });
    const counts = data.map(t => t.count);
    const maxVal = Math.max(...counts, 1);
    const yMax = this.niceMax(maxVal);

    this.trendChart = new Chart(canvas, {
      type: 'line',
      data: {
        labels,
        datasets: [{
          label: 'Registrations',
          data: counts,
          borderColor: '#3b82f6', // Slate/Blue trend line
          backgroundColor: 'rgba(59, 130, 246, 0.03)',
          borderWidth: 2,
          pointBackgroundColor: '#3b82f6',
          pointBorderColor: '#ffffff',
          pointBorderWidth: 2,
          pointRadius: counts.filter(c => c > 0).length <= 1 ? 6 : 4,
          pointHoverRadius: 6,
          fill: true,
          tension: 0.35,
          spanGaps: true,
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            backgroundColor: '#0f172a',
            titleColor: '#fff',
            bodyColor: '#d1d5db',
            padding: 10,
            cornerRadius: 6,
            callbacks: {
              label: ctx => ` ${ctx.parsed.y} registrations`
            }
          }
        },
        scales: {
          x: {
            grid: { display: false },
            ticks: {
              color: '#9ca3af',
              font: { size: 11, family: "'Inter', sans-serif" },
              maxRotation: 0,
              autoSkip: false,
            },
            border: { display: false },
          },
          y: {
            beginAtZero: true,
            min: 0,
            max: yMax,
            grid: { color: '#f3f4f6', drawTicks: false },
            ticks: {
              color: '#9ca3af',
              font: { size: 11, family: "'Inter', sans-serif" },
              maxTicksLimit: 5,
              padding: 8,
              callback: (val) => Number.isInteger(val) ? val : null,
            },
            border: { display: false },
          }
        }
      }
    });
  }

  private renderBarChart(): void {
    const canvas = this.barCanvasRef?.nativeElement;
    if (!canvas) return;

    this.barChart?.destroy();

    const courses = this.top5Courses;
    const labels = courses.map(c =>
      c.courseCode.length > 10 ? c.courseCode.slice(0, 10) + '…' : c.courseCode
    );
    const fullLabels = courses.map(c => c.courseCode); // for tooltip
    const counts = courses.map(c => c.enrollmentCount);
    const maxVal = Math.max(...counts, 1);
    const yMax = this.niceMax(maxVal);

    this.barChart = new Chart(canvas, {
      type: 'bar',
      data: {
        labels,
        datasets: [{
          label: 'Enrollments',
          data: counts,
          backgroundColor: '#000000', // Solid black bars matching screenshot
          minBarLength: 3,
          borderRadius: { topLeft: 8, topRight: 8, bottomLeft: 0, bottomRight: 0 },
          borderSkipped: 'bottom',
          barThickness: 36,
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            backgroundColor: '#0f172a',
            titleColor: '#fff',
            bodyColor: '#d1d5db',
            padding: 10,
            cornerRadius: 6,
            callbacks: {
              title: (items) => fullLabels[items[0].dataIndex] ?? labels[items[0].dataIndex],
              label: ctx => ` ${ctx.parsed.y} enrollments`
            }
          }
        },
        scales: {
          x: {
            grid: { display: false },
            ticks: {
              color: '#9ca3af',
              font: { size: 11, family: "'Inter', sans-serif" },
              maxRotation: 0,
              autoSkip: false,
            },
            border: { display: false },
          },
          y: {
            beginAtZero: true,
            min: 0,
            max: yMax,
            grid: { color: '#f3f4f6', drawTicks: false },
            ticks: {
              color: '#9ca3af',
              font: { size: 11, family: "'Inter', sans-serif" },
              maxTicksLimit: 5,
              padding: 8,
              callback: (val) => Number.isInteger(val) ? val : null,
            },
            border: { display: false },
          }
        }
      }
    });
  }

  // ── Y-axis scaling ────────────────────────────────────────────────────────

  /**
   * Returns a "nice" ceiling for a Y axis max value.
   * Rounds up to the nearest step based on magnitude (5, 10, 25, 50, 100…)
   * and adds ~15% headroom so the tallest bar/point doesn't touch the top.
   */
  private niceMax(rawMax: number): number {
    if (rawMax <= 0) return 10;
    const withHeadroom = rawMax * 1.15;
    const magnitude = Math.pow(10, Math.floor(Math.log10(withHeadroom)));
    const steps = [1, 2, 5, 10];
    for (const s of steps) {
      const candidate = Math.ceil(withHeadroom / (s * magnitude)) * s * magnitude;
      if (candidate >= withHeadroom) return candidate;
    }
    return Math.ceil(withHeadroom / magnitude) * magnitude;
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
