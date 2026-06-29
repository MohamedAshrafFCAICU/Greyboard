import { Component, OnInit, OnDestroy, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Subscription } from 'rxjs';
import { AdminStateService } from '../../services/admin-state.service';
import { AuditLogItem, AuditLogsQueryParams, PaginatedResult } from '../../models/admin.models';

@Component({
  selector: 'app-activity-logs',
  standalone: true,
  imports: [CommonModule, FormsModule],
  templateUrl: './activity-logs.component.html',
  styleUrl: './activity-logs.component.css'
})
export class ActivityLogsComponent implements OnInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private subscriptions = new Subscription();

  // Observable bindings
  logsResult: PaginatedResult<AuditLogItem> | null = null;
  loading = false;
  error = '';

  // Filter Bindings
  searchQuery = '';
  selectedAction = '';
  selectedEntityType = '';
  userIdQuery = '';
  fromDateQuery = '';
  toDateQuery = '';

  // Pagination
  pageIndex = 1;
  pageSize = 5;

  // Dropdown lists matching screenshots exactly
  actionTypes: string[] = [
    'RoleChange',
    'LoginFailed',
    'CourseDelete',
    'CourseCreate',
    'Enrollment',
    'UserCreate',
    'UserUpdate',
    'UserDelete',
    'UserActivate',
    'UserDeactivate',
    'SystemBackup',
    'QRAttendance',
    'PlagiarismDetected',
    'CourseArchive',
    'BulkEnrollment'
  ];

  entityTypes: string[] = [
    'user',
    'course',
    'enrollment',
    'system',
    'security',
    'attendance'
  ];

  private searchTimeout: any;

  ngOnInit(): void {
    this.subscriptions.add(
      this.state.loading$.subscribe(l => this.loading = l)
    );

    this.subscriptions.add(
      this.state.auditLogs$.subscribe(res => this.logsResult = res)
    );

    this.subscriptions.add(
      this.state.error$.subscribe(e => this.error = e)
    );

    // Initial load
    this.loadLogs();
  }

  ngOnDestroy(): void {
    this.subscriptions.unsubscribe();
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
  }

  loadLogs(): void {
    const query: AuditLogsQueryParams = {
      pageIndex: this.pageIndex,
      pageSize: this.pageSize
    };

    if (this.searchQuery.trim()) {
      query.search = this.searchQuery.trim();
    }
    if (this.selectedAction) {
      query.action = this.selectedAction;
    }
    if (this.selectedEntityType) {
      query.entityType = this.selectedEntityType;
    }
    if (this.userIdQuery.trim()) {
      query.userId = this.userIdQuery.trim();
    }

    // Convert datepicker strings (YYYY-MM-DD) to ISO format
    if (this.fromDateQuery && !isNaN(Date.parse(this.fromDateQuery))) {
      const fromDateObj = new Date(this.fromDateQuery);
      fromDateObj.setHours(0, 0, 0, 0);
      query.fromDate = fromDateObj.toISOString();
    }
    if (this.toDateQuery && !isNaN(Date.parse(this.toDateQuery))) {
      const toDateObj = new Date(this.toDateQuery);
      toDateObj.setHours(23, 59, 59, 999);
      query.toDate = toDateObj.toISOString();
    }

    this.state.loadAuditLogs(query);
  }

  onFilterChange(): void {
    this.pageIndex = 1;
    this.loadLogs();
  }

  onSearchInput(): void {
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
    this.searchTimeout = setTimeout(() => {
      this.onFilterChange();
    }, 400);
  }

  // Pagination Actions
  nextPage(): void {
    if (this.pageIndex < this.totalPages) {
      this.pageIndex++;
      this.loadLogs();
    }
  }

  prevPage(): void {
    if (this.pageIndex > 1) {
      this.pageIndex--;
      this.loadLogs();
    }
  }

  // Helper getters for layout ranges
  get totalCount(): number {
    return this.logsResult?.totalCount ?? 0;
  }

  get totalPages(): number {
    return this.logsResult?.totalPages ?? 1;
  }

  get startRange(): number {
    if (this.totalCount === 0) return 0;
    return (this.pageIndex - 1) * this.pageSize + 1;
  }

  get endRange(): number {
    const end = this.pageIndex * this.pageSize;
    return end > this.totalCount ? this.totalCount : end;
  }

  // UI styling helpers
  getEntityIconClass(entityType: string): string {
    switch (entityType?.toLowerCase()) {
      case 'user':
        return 'fa-solid fa-user-group';
      case 'course':
        return 'fa-solid fa-book';
      case 'enrollment':
        return 'fa-solid fa-users';
      case 'attendance':
        return 'fa-solid fa-clipboard-user';
      case 'security':
        return 'fa-solid fa-shield-halved';
      case 'system':
      default:
        return 'fa-solid fa-wave-square';
    }
  }

  getEntityColorClass(entityType: string): string {
    switch (entityType?.toLowerCase()) {
      case 'user':
        return 'icon-blue bg-blue-dim';
      case 'course':
        return 'icon-purple bg-purple-dim';
      case 'enrollment':
        return 'icon-blue bg-blue-dim';
      case 'attendance':
        return 'icon-green bg-green-dim';
      case 'security':
        return 'icon-red bg-red-dim';
      case 'system':
      default:
        return 'icon-green bg-green-dim';
    }
  }
}
