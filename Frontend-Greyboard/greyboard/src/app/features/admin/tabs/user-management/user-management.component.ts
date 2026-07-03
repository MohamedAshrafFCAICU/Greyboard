import { Component, OnInit, OnDestroy, inject, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { Subscription } from 'rxjs';
import { AdminStateService } from '../../services/admin-state.service';
import { 
  AdminUserListItem, 
  AdminUserDetailData, 
  UserRole, 
  AdminUsersQueryParams, 
  PaginatedResult,
  CreateAdminUserRequest,
  UpdateAdminUserRequest
} from '../../models/admin.models';

@Component({
  selector: 'app-user-management',
  standalone: true,
  imports: [CommonModule, FormsModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './user-management.component.html',
  styleUrl: './user-management.component.css'
})
export class UserManagementComponent implements OnInit, OnDestroy {
  private readonly state = inject(AdminStateService);
  private readonly cdr = inject(ChangeDetectorRef);
  private subscriptions = new Subscription();

  // State bindings
  usersResult: PaginatedResult<AdminUserListItem> | null = null;
  selectedUser: AdminUserDetailData | null = null;
  loading = false;
  error = '';

  // Search/Filters model
  searchQuery = '';
  selectedRole = '';
  selectedSortBy = '';
  emailVerifiedFilter = ''; // '', 'true', 'false'
  isLockedOutFilter = '';   // '', 'true', 'false'

  // Pagination
  pageIndex = 1;
  pageSize = 5;

  // Modals Visibility
  showAddModal = false;
  showEditModal = false;
  showSecurityModal = false; // key icon modal for Change Role & Reset Password
  showSessionsModal = false; // computer icon modal for active user sessions

  // Selected active item for edits/details
  activeUser: AdminUserListItem | null = null;

  // Add User Form
  addForm = {
    firstName: '',
    lastName: '',
    email: '',
    password: '',
    confirmPassword: '',
    title: '',
    role: 'Student' as UserRole
  };
  showPassword = false;

  // Edit User Form
  editForm = {
    firstName: '',
    lastName: '',
    title: '',
    country: ''
  };

  // Security actions form
  newRole: UserRole = 'Student';

  // Custom Modal dialog properties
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

  private searchTimeout: any;

  ngOnInit(): void {
    this.subscriptions.add(
      this.state.loading$.subscribe(l => {
        this.loading = l;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.users$.subscribe(res => {
        this.usersResult = res;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.selectedUser$.subscribe(u => {
        this.selectedUser = u;
        this.cdr.markForCheck();
      })
    );

    this.subscriptions.add(
      this.state.error$.subscribe(e => {
        this.error = e;
        this.cdr.markForCheck();
      })
    );

    this.loadUsersList();
  }

  ngOnDestroy(): void {
    this.subscriptions.unsubscribe();
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
  }

  // Custom Dialog helper methods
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

  // Load user records with active filters
  loadUsersList(): void {
    const query: AdminUsersQueryParams = {
      pageIndex: this.pageIndex,
      pageSize: this.pageSize
    };

    if (this.searchQuery.trim()) {
      query.search = this.searchQuery.trim();
    }
    if (this.selectedRole) {
      query.role = this.selectedRole as UserRole;
    }
    if (this.selectedSortBy) {
      query.sortBy = this.selectedSortBy as 'name' | 'email' | 'createdon';
    }
    if (this.emailVerifiedFilter !== '') {
      query.emailVerified = this.emailVerifiedFilter === 'true';
    }
    if (this.isLockedOutFilter !== '') {
      query.isLockedOut = this.isLockedOutFilter === 'true';
    }

    this.state.loadUsers(query);
  }

  onFilterChange(): void {
    this.pageIndex = 1;
    this.loadUsersList();
  }

  onSearchInput(): void {
    if (this.searchTimeout) {
      clearTimeout(this.searchTimeout);
    }
    this.searchTimeout = setTimeout(() => {
      this.onFilterChange();
    }, 400);
  }

  // Add User Actions
  openAddModal(): void {
    this.addForm = {
      firstName: '',
      lastName: '',
      email: '',
      password: '',
      confirmPassword: '',
      title: '',
      role: 'Student'
    };
    this.showPassword = false;
    this.showAddModal = true;
  }

  closeAddModal(): void {
    this.showAddModal = false;
  }

  submitAddUser(): void {
    if (!this.addForm.firstName.trim() || !this.addForm.lastName.trim() || !this.addForm.email.trim() || !this.addForm.password.trim()) {
      this.openAlert('Validation Error', 'Please fill out all required fields.');
      return;
    }
    if (this.addForm.password !== this.addForm.confirmPassword) {
      this.openAlert('Validation Error', 'Passwords do not match.');
      return;
    }

    const request: CreateAdminUserRequest = {
      firstName: this.addForm.firstName.trim(),
      lastName: this.addForm.lastName.trim(),
      email: this.addForm.email.trim(),
      password: this.addForm.password,
      title: this.addForm.title.trim(),
      role: this.addForm.role
    };

    this.state.createUser(request, 
      () => {
        this.closeAddModal();
        this.loadUsersList();
      }, 
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to create user');
      }
    );
  }

  // Edit User Actions
  openEditModal(user: AdminUserListItem): void {
    this.activeUser = user;
    this.editForm = {
      firstName: user.firstName,
      lastName: user.lastName,
      title: user.title || '',
      country: user.country || ''
    };
    this.showEditModal = true;
  }

  closeEditModal(): void {
    this.showEditModal = false;
    this.activeUser = null;
  }

  submitEditUser(): void {
    if (!this.activeUser) return;
    if (!this.editForm.firstName.trim() || !this.editForm.lastName.trim()) {
      this.openAlert('Validation Error', 'First Name and Last Name are required.');
      return;
    }

    const request: UpdateAdminUserRequest = {
      firstName: this.editForm.firstName.trim(),
      lastName: this.editForm.lastName.trim(),
      title: this.editForm.title.trim(),
      country: this.editForm.country.trim()
    };

    this.state.updateUser(this.activeUser.id, request,
      () => {
        this.closeEditModal();
        this.loadUsersList();
      },
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to update user details.');
      }
    );
  }

  // Security (Role and Reset Pass) actions modal
  openSecurityModal(user: AdminUserListItem): void {
    this.activeUser = user;
    this.newRole = user.roles[0] || 'Student';
    this.showSecurityModal = true;
  }

  closeSecurityModal(): void {
    this.showSecurityModal = false;
    this.activeUser = null;
  }

  submitChangeRole(): void {
    if (!this.activeUser) return;
    this.state.changeUserRole(this.activeUser.id, { role: this.newRole },
      () => {
        this.closeSecurityModal();
        this.loadUsersList();
      },
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to update user role.');
      }
    );
  }

  triggerPasswordReset(): void {
    if (!this.activeUser) return;
    
    this.openConfirm(
      'Force Password Reset',
      `Are you sure you want to force a password reset for ${this.activeUser.firstName} ${this.activeUser.lastName}?`,
      false,
      () => {
        this.state.forcePasswordReset(this.activeUser!.id,
          () => {
            this.openAlert('Success', 'Password reset link triggered successfully.');
            this.closeSecurityModal();
          },
          (err) => {
            this.openAlert('Error', err?.error?.message || 'Failed to trigger password reset.');
          }
        );
      }
    );
  }

  // Sessions actions modal
  openSessionsModal(user: AdminUserListItem): void {
    this.activeUser = user;
    this.state.loadUserById(user.id);
    this.showSessionsModal = true;
  }

  closeSessionsModal(): void {
    this.showSessionsModal = false;
    this.activeUser = null;
  }

  revokeSession(sessionId: string): void {
    if (!this.activeUser) return;
    this.state.revokeSession(this.activeUser.id, sessionId,
      () => {},
      (err) => {
        this.openAlert('Error', err?.error?.message || 'Failed to revoke session.');
      }
    );
  }

  revokeAllSessions(): void {
    if (!this.activeUser) return;
    
    this.openConfirm(
      'Revoke All Sessions',
      `Revoke all active sessions for ${this.activeUser.firstName} ${this.activeUser.lastName}?`,
      true,
      () => {
        this.state.revokeAllSessions(this.activeUser!.id,
          () => {},
          (err) => {
            this.openAlert('Error', err?.error?.message || 'Failed to revoke sessions.');
          }
        );
      }
    );
  }

  // Deactivate / Reactivate
  toggleDeactivateUser(user: AdminUserListItem): void {
    if (user.isLockedOut) {
      this.state.reactivateUser(user.id,
        () => {
          this.loadUsersList();
        },
        (err) => {
          this.openAlert('Error', err?.error?.message || 'Failed to reactivate user.');
        }
      );
    } else {
      this.openConfirm(
        'Deactivate User',
        `Deactivate user account for ${user.firstName} ${user.lastName}?`,
        true,
        () => {
          this.state.deactivateUser(user.id,
            () => {
              this.loadUsersList();
            },
            (err) => {
              this.openAlert('Error', err?.error?.message || 'Failed to deactivate user.');
            }
          );
        }
      );
    }
  }

  // Delete User
  triggerDeleteUser(user: AdminUserListItem): void {
    this.openConfirm(
      'Delete User',
      `Are you absolutely sure you want to delete ${user.firstName} ${user.lastName}? This action is irreversible.`,
      true,
      () => {
        this.state.deleteUser(user.id,
          () => {
            this.loadUsersList();
          },
          (err) => {
            this.openAlert('Error', err?.error?.message || 'Failed to delete user.');
          }
        );
      }
    );
  }

  // Export spreadsheet matching screenshot button
  exportUsersCSV(): void {
    if (!this.usersResult || this.usersResult.items.length === 0) {
      this.openAlert('Information', 'No user records available to export.');
      return;
    }

    const headers = ['First Name', 'Last Name', 'Email', 'Role', 'Status', 'Join Date'];
    const rows = this.usersResult.items.map(u => [
      u.firstName,
      u.lastName,
      u.email,
      u.roles.join(', '),
      u.isLockedOut ? 'inactive' : 'active',
      new Date(u.createdOn).toLocaleDateString()
    ]);

    const csvContent = [
      headers.join(','), 
      ...rows.map(r => r.map(val => `"${val}"`).join(','))
    ].join('\n');

    const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.setAttribute('href', url);
    link.setAttribute('download', `greyboard_users_export.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  }

  // Pagination getters & methods
  get totalCount(): number {
    return this.usersResult?.totalCount ?? 0;
  }

  get totalPages(): number {
    return this.usersResult?.totalPages ?? 1;
  }

  get startRange(): number {
    if (this.totalCount === 0) return 0;
    return (this.pageIndex - 1) * this.pageSize + 1;
  }

  get endRange(): number {
    const end = this.pageIndex * this.pageSize;
    return end > this.totalCount ? this.totalCount : end;
  }

  nextPage(): void {
    if (this.pageIndex < this.totalPages) {
      this.pageIndex++;
      this.loadUsersList();
    }
  }

  prevPage(): void {
    if (this.pageIndex > 1) {
      this.pageIndex--;
      this.loadUsersList();
    }
  }

  togglePasswordVisibility(): void {
    this.showPassword = !this.showPassword;
  }
}
