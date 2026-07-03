import { Component, OnInit, OnDestroy, inject, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Subscription } from 'rxjs';
import { AdminStateService } from '../../services/admin-state.service';
import { 
  SystemAnnouncementData, 
  AnnouncementPriority, 
  UserRole,
  CreateSystemAnnouncementRequest,
  UpdateSystemAnnouncementRequest
} from '../../models/admin.models';

@Component({
  selector: 'app-system-announcement',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './system-announcement.component.html',
  styleUrl: './system-announcement.component.css'
})
export class SystemAnnouncementComponent implements OnInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);
  private subscriptions = new Subscription();

  // State bindings
  announcements: SystemAnnouncementData[] = [];
  loading = false;
  error = '';

  // Pagination
  pageIndex = 1;
  pageSize = 50;

  // Modals Visibility
  showCreateModal = false;
  showEditModal = false;
  activeAnnouncement: SystemAnnouncementData | null = null;

  // Create Form model
  createForm = {
    title: '',
    content: '',
    priority: 1 as AnnouncementPriority, // Normal by default
    targetRole: '' as string, // '' represents All Users (maps to null)
    expiresAt: ''
  };

  // Edit Form model
  editForm = {
    title: '',
    content: '',
    priority: 1 as AnnouncementPriority,
    targetRole: '',
    expiresAt: ''
  };

  // Custom Confirmation / Alert Modals
  confirmModal = {
    show: false,
    title: '',
    message: '',
    isDanger: false,
    onConfirm: () => {}
  };

  alertModal = {
    show: false,
    title: '',
    message: ''
  };

  ngOnInit(): void {
    this.subscriptions.add(
      this.state.loading$.subscribe(l => {
        this.loading = l;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.announcements$.subscribe(list => {
        const items = Array.isArray(list) ? list : ((list as any)?.items || (list as any)?.data || (list as any)?.announcements || []);
        // Sort announcements: newest published/created first
        this.announcements = [...items].sort((a, b) => {
          const dateA = new Date(a.publishedAt || a.createdOn).getTime();
          const dateB = new Date(b.publishedAt || b.createdOn).getTime();
          return dateB - dateA;
        });
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.error$.subscribe(e => {
        this.error = e;
        this.cdr.markForCheck();
      })
    );

    this.state.loadSystemAnnouncements();
  }

  ngOnDestroy(): void {
    this.subscriptions.unsubscribe();
  }

  // Custom Confirm/Alert helpers
  openConfirm(title: string, message: string, isDanger: boolean, onConfirm: () => void): void {
    this.confirmModal = {
      show: true,
      title,
      message,
      isDanger,
      onConfirm
    };
  }

  closeConfirm(): void {
    this.confirmModal.show = false;
  }

  executeConfirm(): void {
    this.confirmModal.onConfirm();
    this.closeConfirm();
  }

  openAlert(title: string, message: string): void {
    this.alertModal = {
      show: true,
      title,
      message
    };
  }

  closeAlert(): void {
    this.alertModal.show = false;
  }

  // Map role dropdown string value to nullable UserRole for backend payload
  private getTargetRolePayload(roleStr: string): UserRole | null {
    if (!roleStr || roleStr === 'All' || roleStr === '') {
      return null;
    }
    return roleStr as UserRole;
  }

  // Map expiration date string to ISO format or null
  private getExpiresAtPayload(dateStr: string): string | null {
    if (!dateStr) return null;
    try {
      return new Date(dateStr).toISOString();
    } catch (e) {
      return null;
    }
  }

  // Create Announcement
  openCreateModal(): void {
    this.createForm = {
      title: '',
      content: '',
      priority: 1, // Normal
      targetRole: '', // All
      expiresAt: ''
    };
    this.showCreateModal = true;
  }

  closeCreateModal(): void {
    this.showCreateModal = false;
  }

  submitCreate(): void {
    if (!this.createForm.title.trim() || !this.createForm.content.trim()) {
      this.openAlert('Validation Error', 'Title and Content are required fields.');
      return;
    }

    const payload: CreateSystemAnnouncementRequest = {
      title: this.createForm.title.trim(),
      content: this.createForm.content.trim(),
      priority: +this.createForm.priority as AnnouncementPriority,
      targetRole: this.getTargetRolePayload(this.createForm.targetRole),
      expiresAt: this.getExpiresAtPayload(this.createForm.expiresAt)
    };

    this.state.createSystemAnnouncement(payload,
      () => {
        this.closeCreateModal();
        this.pageIndex = 1; // Reset to page 1
      },
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to create system announcement.');
      }
    );
  }

  // Edit Announcement
  openEditModal(announcement: SystemAnnouncementData): void {
    this.activeAnnouncement = announcement;
    
    // Map expiresAt to 'yyyy-MM-ddThh:mm' format for datetime-local input binding
    let expiresAtLocalStr = '';
    if (announcement.expiresAt) {
      const dateObj = new Date(announcement.expiresAt);
      const offsetMs = dateObj.getTimezoneOffset() * 60000;
      expiresAtLocalStr = new Date(dateObj.getTime() - offsetMs).toISOString().slice(0, 16);
    }

    this.editForm = {
      title: announcement.title,
      content: announcement.content,
      priority: announcement.priority,
      targetRole: announcement.targetRole || '',
      expiresAt: expiresAtLocalStr
    };
    this.showEditModal = true;
  }

  closeEditModal(): void {
    this.showEditModal = false;
    this.activeAnnouncement = null;
  }

  submitEdit(): void {
    if (!this.activeAnnouncement) return;
    if (!this.editForm.title.trim() || !this.editForm.content.trim()) {
      this.openAlert('Validation Error', 'Title and Content are required fields.');
      return;
    }

    const payload: UpdateSystemAnnouncementRequest = {
      title: this.editForm.title.trim(),
      content: this.editForm.content.trim(),
      priority: +this.editForm.priority as AnnouncementPriority,
      targetRole: this.getTargetRolePayload(this.editForm.targetRole),
      expiresAt: this.getExpiresAtPayload(this.editForm.expiresAt)
    };

    this.state.updateSystemAnnouncement(
      this.activeAnnouncement.id,
      payload,
      () => {
        this.closeEditModal();
      },
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to save announcement changes.');
      }
    );
  }

  // Delete Announcement
  triggerDelete(announcement: SystemAnnouncementData): void {
    this.openConfirm(
      'Delete Announcement',
      `Are you sure you want to delete announcement "${announcement.title}"? This cannot be undone.`,
      true,
      () => {
        this.state.deleteSystemAnnouncement(announcement.id,
          () => {},
          (err) => {
            this.openAlert('Error', err?.error?.message || 'Failed to delete announcement.');
          }
        );
      }
    );
  }

  // Local Pagination calculations
  get totalCount(): number {
    return this.announcements.length;
  }

  get totalPages(): number {
    return Math.ceil(this.totalCount / this.pageSize) || 1;
  }

  get startRange(): number {
    if (this.totalCount === 0) return 0;
    return (this.pageIndex - 1) * this.pageSize + 1;
  }

  get endRange(): number {
    const end = this.pageIndex * this.pageSize;
    return end > this.totalCount ? this.totalCount : end;
  }

  get paginatedAnnouncements(): SystemAnnouncementData[] {
    const start = (this.pageIndex - 1) * this.pageSize;
    return this.announcements.slice(start, start + this.pageSize);
  }

  nextPage(): void {
    if (this.pageIndex < this.totalPages) {
      this.pageIndex++;
    }
  }

  prevPage(): void {
    if (this.pageIndex > 1) {
      this.pageIndex--;
    }
  }

  // UI Helpers
  getPriorityLabel(priority: AnnouncementPriority): string {
    switch (+priority) {
      case 0: return 'Low';
      case 2: return 'High';
      case 3: return 'Critical';
      case 1:
      default: return 'Normal';
    }
  }

  getPriorityClass(priority: AnnouncementPriority): string {
    switch (+priority) {
      case 0: return 'priority-low';
      case 2: return 'priority-high';
      case 3: return 'priority-critical';
      case 1:
      default: return 'priority-normal';
    }
  }

  getStatusClass(status: string): string {
    switch (status?.toLowerCase()) {
      case 'published': return 'status-published';
      case 'expired': return 'status-expired';
      case 'draft':
      default: return 'status-draft';
    }
  }
}
