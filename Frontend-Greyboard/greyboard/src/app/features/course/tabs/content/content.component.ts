import { Component, inject, OnInit, OnDestroy, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { DragDropModule, CdkDragDrop, moveItemInArray } from '@angular/cdk/drag-drop';

import { CourseStateService } from '../../services/course-state.service';
import { CourseApiService } from '../../api/course-api.service';
import { ModuleData, UserRole, CreateModuleRequest, UpdateModuleRequest } from '../../models/course.model';

@Component({
  selector: 'app-content',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, DragDropModule],
  templateUrl: './content.component.html',
  styleUrl: './content.component.css'
})
export class ContentComponent implements OnInit, OnDestroy {
  private readonly route = inject(ActivatedRoute);
  private readonly courseState = inject(CourseStateService);
  private readonly courseApi = inject(CourseApiService);
  private readonly fb = inject(FormBuilder);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  userRole = signal<UserRole | null>(null);
  modules = signal<ModuleData[]>([]);
  expandedModules = signal<Set<string>>(new Set());

  // Loading / error states
  loadingModules = signal(false);
  loadError = signal('');

  // Add Module modal
  showAddModal = signal(false);
  addForm!: FormGroup;
  addSubmitting = signal(false);
  addError = signal('');
  addSuccess = signal(false);

  // Update Module modal
  showUpdateModal = signal(false);
  updateForm!: FormGroup;
  updatingModuleId = signal('');
  updateSubmitting = signal(false);
  updateError = signal('');

  // Delete Module modal
  showDeleteModal = signal(false);
  deletingModule = signal<ModuleData | null>(null);
  deleteSubmitting = signal(false);
  deleteError = signal('');

  // Toast
  toastMessage = signal('');
  toastVisible = signal(false);
  private toastTimer: ReturnType<typeof setTimeout> | null = null;

  ngOnInit(): void {
    this.courseId = this.route.snapshot.parent?.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.addForm = this.fb.group({
      name: ['', [Validators.required, Validators.minLength(5), Validators.maxLength(100)]],
      description: ['', [Validators.maxLength(100)]]
    });

    this.updateForm = this.fb.group({
      name: ['', [Validators.required, Validators.minLength(5), Validators.maxLength(100)]],
      description: ['', [Validators.maxLength(100)]]
    });

    this.loadModules();
  }

  ngOnDestroy(): void {
    this.destroy$.next();
    this.destroy$.complete();
    if (this.toastTimer) clearTimeout(this.toastTimer);
  }

  get isCreator(): boolean {
    return this.userRole() === 'Creator';
  }

  get isCreatorOrInstructor(): boolean {
    return this.userRole() === 'Creator' || this.userRole() === 'Instructor';
  }

  // ── Module Loading ──────────────────────────────────────────────────────────

  loadModules(): void {
    this.loadingModules.set(true);
    this.loadError.set('');

    this.courseApi.getAllModules(this.courseId).subscribe({
      next: (res) => {
        this.loadingModules.set(false);
        if (res.success && res.data) {
          const sorted = [...res.data].sort((a, b) => a.orderIndex - b.orderIndex);
          this.modules.set(sorted);
        } else {
          this.loadError.set(res.message || 'Failed to load modules.');
        }
      },
      error: () => {
        this.loadingModules.set(false);
        this.loadError.set('Failed to load modules. Please try again.');
      }
    });
  }

  // ── Collapse / Expand ───────────────────────────────────────────────────────

  toggleModule(moduleId: string): void {
    const current = new Set(this.expandedModules());
    if (current.has(moduleId)) {
      current.delete(moduleId);
    } else {
      current.add(moduleId);
    }
    this.expandedModules.set(current);
  }

  isExpanded(moduleId: string): boolean {
    return this.expandedModules().has(moduleId);
  }

  // ── Add Module ──────────────────────────────────────────────────────────────

  openAddModal(): void {
    this.addForm.reset();
    this.addError.set('');
    this.addSuccess.set(false);
    this.showAddModal.set(true);
  }

  closeAddModal(): void {
    this.showAddModal.set(false);
  }

  submitAddModule(): void {
    this.addForm.markAllAsTouched();
    if (this.addForm.invalid) return;

    this.addSubmitting.set(true);
    this.addError.set('');

    const body: CreateModuleRequest = {
      name: this.addForm.value.name.trim(),
      description: this.addForm.value.description?.trim() || undefined
    };

    this.courseApi.createModule(this.courseId, body).subscribe({
      next: (res) => {
        this.addSubmitting.set(false);
        if (res.success && res.data) {
          this.modules.update(list => [...list, res.data!]);
          this.closeAddModal();
          this.showToast('Module created successfully.');
        } else {
          this.addError.set(res.message || 'Failed to create module.');
        }
      },
      error: (err) => {
        this.addSubmitting.set(false);
        this.addError.set(err?.error?.message || 'Failed to create module.');
      }
    });
  }

  // ── Update Module ───────────────────────────────────────────────────────────

  openUpdateModal(module: ModuleData): void {
    this.updatingModuleId.set(module.moduleId);
    this.updateForm.patchValue({
      name: module.name,
      description: module.description ?? ''
    });
    this.updateError.set('');
    this.showUpdateModal.set(true);
  }

  closeUpdateModal(): void {
    this.showUpdateModal.set(false);
  }

  submitUpdateModule(): void {
    this.updateForm.markAllAsTouched();
    if (this.updateForm.invalid) return;

    this.updateSubmitting.set(true);
    this.updateError.set('');

    const body: UpdateModuleRequest = {
      name: this.updateForm.value.name.trim(),
      description: this.updateForm.value.description?.trim() || undefined
    };

    this.courseApi.updateModule(this.courseId, this.updatingModuleId(), body).subscribe({
      next: (res) => {
        this.updateSubmitting.set(false);
        if (res.success && res.data) {
          const updated = res.data;
          this.modules.update(list => list.map(m => m.moduleId === updated.moduleId ? updated : m));
          this.closeUpdateModal();
          this.showToast('Module updated successfully.');
        } else {
          this.updateError.set(res.message || 'Failed to update module.');
        }
      },
      error: (err) => {
        this.updateSubmitting.set(false);
        this.updateError.set(err?.error?.message || 'Failed to update module.');
      }
    });
  }

  // ── Delete Module ───────────────────────────────────────────────────────────

  openDeleteModal(module: ModuleData): void {
    this.deletingModule.set(module);
    this.deleteError.set('');
    this.showDeleteModal.set(true);
  }

  closeDeleteModal(): void {
    this.showDeleteModal.set(false);
    this.deletingModule.set(null);
  }

  confirmDelete(): void {
    const module = this.deletingModule();
    if (!module) return;

    this.deleteSubmitting.set(true);
    this.deleteError.set('');

    this.courseApi.deleteModule(this.courseId, module.moduleId).subscribe({
      next: (res) => {
        this.deleteSubmitting.set(false);
        if (res.success) {
          this.modules.update(list => list.filter(m => m.moduleId !== module.moduleId));
          this.closeDeleteModal();
          this.showToast('Module deleted successfully.');
        } else {
          this.deleteError.set(res.message || 'Failed to delete module.');
        }
      },
      error: (err) => {
        this.deleteSubmitting.set(false);
        this.deleteError.set(err?.error?.message || 'Failed to delete module.');
      }
    });
  }

  // ── Drag & Drop Reorder ─────────────────────────────────────────────────────

  onDrop(event: CdkDragDrop<ModuleData[]>): void {
    if (event.previousIndex === event.currentIndex) return;

    const previous = [...this.modules()];
    const reordered = [...this.modules()];
    moveItemInArray(reordered, event.previousIndex, event.currentIndex);
    this.modules.set(reordered);

    const moduleIds = reordered.map(m => m.moduleId);
    this.courseApi.reorderModules(this.courseId, { moduleIds }).subscribe({
      next: (res) => {
        if (res.success && res.data) {
          this.modules.set([...res.data].sort((a, b) => a.orderIndex - b.orderIndex));
        }
      },
      error: () => {
        this.modules.set(previous);
        this.showToast('Failed to reorder modules. Order reverted.');
      }
    });
  }

  // ── Toast ───────────────────────────────────────────────────────────────────

  showToast(message: string): void {
    if (this.toastTimer) clearTimeout(this.toastTimer);
    this.toastMessage.set(message);
    this.toastVisible.set(true);
    this.toastTimer = setTimeout(() => this.toastVisible.set(false), 3000);
  }

  // ── Form helpers ────────────────────────────────────────────────────────────

  get af() { return this.addForm.controls; }
  get uf() { return this.updateForm.controls; }
}
