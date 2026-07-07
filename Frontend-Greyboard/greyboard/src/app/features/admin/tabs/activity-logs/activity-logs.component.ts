import { Component, OnInit, OnDestroy, inject, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Subscription } from 'rxjs';
import { AdminStateService } from '../../services/admin-state.service';
import { AuditLogItem, AuditLogsQueryParams, PaginatedResult } from '../../models/admin.models';

@Component({
  selector: 'app-activity-logs',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './activity-logs.component.html',
  styleUrl: './activity-logs.component.css'
})
export class ActivityLogsComponent implements OnInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);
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
  pageSize = 50;

  // Dropdown lists matching exact API enum specification
  actionTypes: string[] = [
    'Create',
    'Update',
    'Delete',
    'Login',
    'Logout',
    'LoginFailed',
    'PasswordChange',
    'PasswordReset',
    'EmailChange',
    'RoleChange',
    'AccountDeactivate',
    'AccountReactivate',
    'AccountDelete',
    'SessionRevoke',
    'CourseArchive',
    'CourseActivate',
    'CourseTransfer',
    'CourseDelete',
    'EnrollmentOverride',
    'SystemAnnouncementCreate',
    'SystemAnnouncementUpdate',
    'SystemAnnouncementDelete',
    'ForcePasswordReset',
    'BulkAction'
  ];

  entityTypes: string[] = [
    'User',
    'Course',
    'Enrollment',
    'Assignment',
    'Quiz',
    'Grade',
    'Attendance',
    'Material',
    'Session',
    'Announcement',
    'SystemAnnouncement',
    'System'
  ];

  private searchTimeout: any;

  ngOnInit(): void {
    this.subscriptions.add(
      this.state.loading$.subscribe(l => {
        this.loading = l;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.auditLogs$.subscribe(res => {
        this.logsResult = res;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.error$.subscribe(e => {
        this.error = e;
        this.cdr.markForCheck();
      })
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

    // Convert local datepicker selections to global UTC ISO format
    if (this.fromDateQuery) {
      query.fromDate = new Date(`${this.fromDateQuery}T00:00:00`).toISOString();
    }
    if (this.toDateQuery) {
      query.toDate = new Date(`${this.toDateQuery}T23:59:59.999`).toISOString();
    }

    this.state.loadAuditLogs(query);
  }

  onFilterChange(): void {
    this.pageIndex = 1;
    this.loadLogs();
  }

  resetFilters(): void {
    this.searchQuery = '';
    this.selectedAction = '';
    this.selectedEntityType = '';
    this.userIdQuery = '';
    this.fromDateQuery = '';
    this.toDateQuery = '';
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
      case 'assignment':
        return 'fa-solid fa-file-pen';
      case 'quiz':
        return 'fa-solid fa-list-check';
      case 'grade':
        return 'fa-solid fa-graduation-cap';
      case 'material':
        return 'fa-solid fa-file-lines';
      case 'session':
        return 'fa-solid fa-desktop';
      case 'announcement':
      case 'systemannouncement':
        return 'fa-solid fa-bullhorn';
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
      case 'enrollment':
      case 'material':
        return 'icon-blue bg-blue-dim';
      case 'course':
      case 'grade':
        return 'icon-purple bg-purple-dim';
      case 'attendance':
      case 'system':
        return 'icon-green bg-green-dim';
      case 'security':
      case 'assignment':
        return 'icon-red bg-red-dim';
      case 'quiz':
      case 'announcement':
      case 'systemannouncement':
        return 'icon-orange bg-orange-dim';
      case 'session':
      default:
        return 'icon-blue bg-blue-dim';
    }
  }
}
