import { Component, inject, OnInit, OnDestroy, signal, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { DragDropModule, CdkDragDrop, moveItemInArray } from '@angular/cdk/drag-drop';
import { AutoRefreshService } from '../../../../core/services/auto-refresh.service';

import { CourseStateService } from '../../services/course-state.service';
import { CourseApiService } from '../../api/course-api.service';
import {
  ModuleData, ModuleMaterialData, UserRole,
  CreateModuleRequest, UpdateModuleRequest
} from '../../models/course.model';

// ── File validation constants ────────────────────────────────────────────────
const MAX_SIZE_DOC   = 30 * 1024 * 1024;   // 30 MB
const MAX_SIZE_IMAGE = 10 * 1024 * 1024;   // 10 MB
const MAX_SIZE_AUDIO = 10 * 1024 * 1024;   // 10 MB
const MAX_SIZE_VIDEO = 500 * 1024 * 1024;  // 500 MB

const EXT_DOC   = ['.pdf', '.doc', '.docx', '.ppt', '.pptx', '.xls', '.xlsx', '.txt'];
const EXT_IMAGE = ['.jpg', '.jpeg', '.png', '.gif', '.webp'];
const EXT_AUDIO = ['.mp3', '.wav', '.aac'];
const EXT_VIDEO = ['.mp4', '.mov', '.avi', '.mkv'];

function getFileCategory(ext: string): 'doc' | 'image' | 'audio' | 'video' | 'unknown' {
  const e = ext.toLowerCase();
  if (EXT_DOC.includes(e))   return 'doc';
  if (EXT_IMAGE.includes(e)) return 'image';
  if (EXT_AUDIO.includes(e)) return 'audio';
  if (EXT_VIDEO.includes(e)) return 'video';
  return 'unknown';
}

function maxSizeForExt(ext: string): number {
  const cat = getFileCategory(ext);
  if (cat === 'doc')   return MAX_SIZE_DOC;
  if (cat === 'image') return MAX_SIZE_IMAGE;
  if (cat === 'audio') return MAX_SIZE_AUDIO;
  if (cat === 'video') return MAX_SIZE_VIDEO;
  return MAX_SIZE_DOC;
}

export function formatFileSize(bytes: number): string {
  if (bytes >= 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + ' MB';
  if (bytes >= 1024)        return (bytes / 1024).toFixed(0) + ' KB';
  return bytes + ' B';
}

export function fileIconClass(ext: string): string {
  const e = ext.toLowerCase().replace('.', '');
  const map: Record<string, string> = {
    pdf:  'fa-file-pdf file-icon-pdf',
    doc:  'fa-file-word file-icon-word', docx: 'fa-file-word file-icon-word',
    ppt:  'fa-file-powerpoint file-icon-ppt', pptx: 'fa-file-powerpoint file-icon-ppt',
    xls:  'fa-file-excel file-icon-excel', xlsx: 'fa-file-excel file-icon-excel',
    txt:  'fa-file-lines file-icon-default',
    jpg:  'fa-image file-icon-default', jpeg: 'fa-image file-icon-default',
    png:  'fa-image file-icon-default', gif:  'fa-image file-icon-default',
    webp: 'fa-image file-icon-default',
    mp3:  'fa-file-audio file-icon-default', wav: 'fa-file-audio file-icon-default',
    aac:  'fa-file-audio file-icon-default',
    mp4:  'fa-file-video file-icon-default', mov: 'fa-file-video file-icon-default',
    avi:  'fa-file-video file-icon-default', mkv: 'fa-file-video file-icon-default',
  };
  return 'fa-regular ' + (map[e] ?? 'fa-file file-icon-default');
}

@Component({
  selector: 'app-content',
  standalone: true,
  imports: [CommonModule, ReactiveFormsModule, FormsModule, DragDropModule],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './content.component.html',
  styleUrl: './content.component.css'
})
export class ContentComponent implements OnInit, OnDestroy {
  private readonly route        = inject(ActivatedRoute);
  private readonly courseState  = inject(CourseStateService);
  private readonly courseApi    = inject(CourseApiService);
  private readonly fb           = inject(FormBuilder);
  private readonly autoRefresh  = inject(AutoRefreshService);
  private readonly cdr          = inject(ChangeDetectorRef);
  private readonly destroy$     = new Subject<void>();

  courseId = '';
  userRole = signal<UserRole | null>(null);
  modules  = signal<ModuleData[]>([]);
  expandedModules = signal<Set<string>>(new Set());

  // Per-module materials map: moduleId → sorted MaterialData[]
  materialsMap = signal<Map<string, ModuleMaterialData[]>>(new Map());

  // Loading / error states
  loadingModules = signal(false);
  loadError      = signal('');

  // ── Add Module modal ──────────────────────────────────────────
  showAddModal    = signal(false);
  addForm!: FormGroup;
  addSubmitting   = signal(false);
  addError        = signal('');
  addSuccess      = signal(false);

  // ── Update Module modal ──────────────────────────────────────
  showUpdateModal    = signal(false);
  updateForm!: FormGroup;
  updatingModuleId   = signal('');
  updateSubmitting   = signal(false);
  updateError        = signal('');

  // ── Delete Module modal ──────────────────────────────────────
  showDeleteModal    = signal(false);
  deletingModule     = signal<ModuleData | null>(null);
  deleteSubmitting   = signal(false);
  deleteError        = signal('');

  // ── Upload Content modal ──────────────────────────────────────────────────
  showUploadModal      = signal(false);
  uploadPresetModuleId = signal<string | null>(null); // null = free-select
  uploadSelectedFile   = signal<File | null>(null);
  uploadFileError      = signal('');
  uploadModuleError    = signal('');
  uploadSubmitting     = signal(false);
  uploadError          = signal('');
  uploadSelectedModuleId = signal('');
  // plain string backing for ngModel in the upload modal
  uploadModuleIdValue = '';

  // ── Delete Material modal ─────────────────────────────────────────────────
  showDeleteMaterialModal  = signal(false);
  deletingMaterial         = signal<{ material: ModuleMaterialData; moduleId: string } | null>(null);
  deleteMaterialSubmitting = signal(false);
  deleteMaterialError      = signal('');

  downloadingIds = signal<Set<string>>(new Set());
  viewingIds = signal<Set<string>>(new Set());

  // ── Toast ─────────────────────────────────────────────────────────────────
  toastMessage = signal('');
  toastVisible = signal(false);
  private toastTimer: ReturnType<typeof setTimeout> | null = null;

  // ── Expose helpers to template ────────────────────────────────────────────
  readonly formatFileSize = formatFileSize;
  readonly fileIconClass  = fileIconClass;

  ngOnInit(): void {
    this.courseId = this.route.snapshot.parent?.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.addForm = this.fb.group({
      name:        ['', [Validators.required, Validators.minLength(5), Validators.maxLength(100)]],
      description: ['', [Validators.maxLength(100)]]
    });

    this.updateForm = this.fb.group({
      name:        ['', [Validators.required, Validators.minLength(5), Validators.maxLength(100)]],
      description: ['', [Validators.maxLength(100)]]
    });

    this.loadModulesWithMaterials();

    this.autoRefresh.refresh$
      .pipe(takeUntil(this.destroy$))
      .subscribe(url => {
        if (url.includes('/content') && this.courseId) {
          this.loadModulesWithMaterials(true);
        }
      });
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

  // ── Module + Materials Loading ────────────────────────────────────────────

  loadModulesWithMaterials(silent = false): void {
    if (!silent) {
      this.loadingModules.set(true);
      this.loadError.set('');
    }

    this.courseApi.getAllModulesWithMaterials(this.courseId).subscribe({
      next: (res) => {
        if (!silent) {
          this.loadingModules.set(false);
        }
        if (res.success && res.data) {
          const sorted = [...res.data].sort((a, b) => a.orderIndex - b.orderIndex);
          this.modules.set(sorted.map(({ materials: _m, ...mod }) => mod));

          const map = new Map<string, ModuleMaterialData[]>();
          for (const mod of sorted) {
            map.set(
              mod.moduleId,
              [...(mod.materials ?? [])].sort((a, b) => a.orderIndex - b.orderIndex)
            );
          }
          this.materialsMap.set(map);
        } else {
          if (!silent) {
            this.loadError.set(res.message || 'Failed to load modules.');
          }
        }
      },
      error: () => {
        // Fallback: load modules only
        this.courseApi.getAllModules(this.courseId).subscribe({
          next: (res) => {
            if (!silent) {
              this.loadingModules.set(false);
            }
            if (res.success && res.data) {
              const sorted = [...res.data].sort((a, b) => a.orderIndex - b.orderIndex);
              this.modules.set(sorted);
              const map = new Map<string, ModuleMaterialData[]>();
              sorted.forEach(m => map.set(m.moduleId, []));
              this.materialsMap.set(map);
            } else {
              if (!silent) {
                this.loadError.set(res.message || 'Failed to load modules.');
              }
            }
          },
          error: () => {
            if (!silent) {
              this.loadingModules.set(false);
              this.loadError.set('Failed to load modules. Please try again.');
            }
          }
        });
      }
    });
  }

  loadModules(): void {
    this.loadModulesWithMaterials();
  }

  getMaterials(moduleId: string): ModuleMaterialData[] {
    return this.materialsMap().get(moduleId) ?? [];
  }

  private setMaterials(moduleId: string, items: ModuleMaterialData[]): void {
    const map = new Map(this.materialsMap());
    map.set(moduleId, items);
    this.materialsMap.set(map);
  }

  // ── Collapse / Expand ────────────────────────────────────────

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

  // ── Add Module ────────────────────────────────────────────────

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
      name:        this.addForm.value.name.trim(),
      description: this.addForm.value.description?.trim() || undefined
    };

    this.courseApi.createModule(this.courseId, body).subscribe({
      next: (res) => {
        this.addSubmitting.set(false);
        if (res.success && res.data) {
          this.modules.update(list => [...list, res.data!]);
          const map = new Map(this.materialsMap());
          map.set(res.data!.moduleId, []);
          this.materialsMap.set(map);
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

  // ── Update Module ─────────────────────────────────────────────

  openUpdateModal(module: ModuleData): void {
    this.updatingModuleId.set(module.moduleId);
    this.updateForm.patchValue({ name: module.name, description: module.description ?? '' });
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
      name:        this.updateForm.value.name.trim(),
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

  // ── Delete Module ─────────────────────────────────────────────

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
          const map = new Map(this.materialsMap());
          map.delete(module.moduleId);
          this.materialsMap.set(map);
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

  // ── Module Drag & Drop Reorder ────────────────────────────────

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

  // ── Upload Content Modal ──────────────────────────────────────────────────

  openUploadModal(presetModuleId: string | null = null): void {
    this.uploadPresetModuleId.set(presetModuleId);
    this.uploadSelectedModuleId.set(presetModuleId ?? '');
    this.uploadModuleIdValue = presetModuleId ?? '';
    this.uploadSelectedFile.set(null);
    this.uploadFileError.set('');
    this.uploadModuleError.set('');
    this.uploadError.set('');
    this.showUploadModal.set(true);
  }

  closeUploadModal(): void {
    this.showUploadModal.set(false);
  }

  onFileSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0] ?? null;
    this.uploadSelectedFile.set(file);
    this.uploadFileError.set('');

    if (!file) return;

    const ext = '.' + file.name.split('.').pop()!.toLowerCase();
    const maxSize = maxSizeForExt(ext);
    if (file.size > maxSize) {
      this.uploadFileError.set(
        `File exceeds the ${formatFileSize(maxSize)} limit for this file type.`
      );
    }
  }

  submitUpload(): void {
    // Validate module selection
    const moduleId = this.uploadModuleIdValue;
    if (!moduleId) {
      this.uploadModuleError.set('Please select a module.');
      return;
    }
    this.uploadModuleError.set('');

    // Validate file
    const file = this.uploadSelectedFile();
    if (!file) {
      this.uploadFileError.set('Please select a file to upload.');
      return;
    }
    if (this.uploadFileError()) return; // size error already set

    this.uploadSubmitting.set(true);
    this.uploadError.set('');

    this.courseApi.uploadMaterialFile(this.courseId, moduleId, { file }).subscribe({
      next: (res) => {
        this.uploadSubmitting.set(false);
        if (res.success && res.data) {
          const current = this.getMaterials(moduleId);
          this.setMaterials(moduleId, [...current, res.data]);
          // Auto-expand the module so the user sees the new file
          const expanded = new Set(this.expandedModules());
          expanded.add(moduleId);
          this.expandedModules.set(expanded);
          this.closeUploadModal();
          this.showToast('Content uploaded successfully.');
        } else {
          this.uploadError.set(res.message || 'Upload failed.');
        }
      },
      error: (err) => {
        this.uploadSubmitting.set(false);
        this.uploadError.set(err?.error?.message || 'Upload failed. Please try again.');
      }
    });
  }

  // ── Download Material ─────────────────────────────────────────────────────

  downloadMaterial(moduleId: string, material: ModuleMaterialData): void {
    const ids = new Set(this.downloadingIds());
    ids.add(material.id);
    this.downloadingIds.set(ids);

    this.courseApi.downloadModuleMaterial(this.courseId, moduleId, material.id).subscribe({
      next: (blob) => {
        const url = URL.createObjectURL(blob);
        const a   = document.createElement('a');
        a.href     = url;
        a.download = material.fileName;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);

        const updated = new Set(this.downloadingIds());
        updated.delete(material.id);
        this.downloadingIds.set(updated);
      },
      error: () => {
        const updated = new Set(this.downloadingIds());
        updated.delete(material.id);
        this.downloadingIds.set(updated);
      }
    });
  }

  isDownloading(materialId: string): boolean {
    return this.downloadingIds().has(materialId);
  }

  isViewing(materialId: string): boolean {
    return this.viewingIds().has(materialId);
  }

  viewMaterial(moduleId: string, material: ModuleMaterialData): void {
    const ids = new Set(this.viewingIds());
    ids.add(material.id);
    this.viewingIds.set(ids);

    this.courseApi.downloadModuleMaterial(this.courseId, moduleId, material.id).subscribe({
      next: (blob) => {
        const ext = material.fileExtension.toLowerCase().replace('.', '');
        const previewable = ['pdf', 'png', 'jpg', 'jpeg', 'gif', 'webp', 'txt', 'mp3', 'wav', 'mp4', 'mov'].includes(ext);
        
        const mimeMap: Record<string, string> = {
          pdf: 'application/pdf',
          txt: 'text/plain',
          jpg: 'image/jpeg', jpeg: 'image/jpeg',
          png: 'image/png', gif: 'image/gif', webp: 'image/webp',
          mp3: 'audio/mpeg', wav: 'audio/wav',
          mp4: 'video/mp4', mov: 'video/quicktime'
        };
        const mimeType = mimeMap[ext] || 'application/octet-stream';
        const cleanBlob = new Blob([blob], { type: mimeType });
        const url = URL.createObjectURL(cleanBlob);

        if (previewable) {
          window.open(url, '_blank');
        } else {
          const a = document.createElement('a');
          a.href = url;
          a.download = material.fileName;
          a.click();
        }

        setTimeout(() => URL.revokeObjectURL(url), 10000);

        const updated = new Set(this.viewingIds());
        updated.delete(material.id);
        this.viewingIds.set(updated);
        this.cdr.markForCheck();
      },
      error: () => {
        const updated = new Set(this.viewingIds());
        updated.delete(material.id);
        this.viewingIds.set(updated);
        this.cdr.markForCheck();
      }
    });
  }

  // ── Delete Material ───────────────────────────────────────────────────────

  openDeleteMaterialModal(moduleId: string, material: ModuleMaterialData): void {
    this.deletingMaterial.set({ material, moduleId });
    this.deleteMaterialError.set('');
    this.showDeleteMaterialModal.set(true);
  }

  closeDeleteMaterialModal(): void {
    this.showDeleteMaterialModal.set(false);
    this.deletingMaterial.set(null);
  }

  confirmDeleteMaterial(): void {
    const target = this.deletingMaterial();
    if (!target) return;

    this.deleteMaterialSubmitting.set(true);
    this.deleteMaterialError.set('');

    const { material, moduleId } = target;
    this.courseApi.deleteModuleMaterial(this.courseId, moduleId, material.id).subscribe({
      next: (res) => {
        this.deleteMaterialSubmitting.set(false);
        if (res.success) {
          const updated = this.getMaterials(moduleId).filter(m => m.id !== material.id);
          this.setMaterials(moduleId, updated);
          this.closeDeleteMaterialModal();
          this.showToast('File deleted successfully.');
        } else {
          this.deleteMaterialError.set(res.message || 'Failed to delete file.');
        }
      },
      error: (err) => {
        this.deleteMaterialSubmitting.set(false);
        this.deleteMaterialError.set(err?.error?.message || 'Failed to delete file.');
      }
    });
  }

  // ── Material Drag & Drop Reorder ──────────────────────────────────────────

  onMaterialDrop(event: CdkDragDrop<ModuleMaterialData[]>, moduleId: string): void {
    if (event.previousIndex === event.currentIndex) return;

    const previous  = [...this.getMaterials(moduleId)];
    const reordered = [...previous];
    moveItemInArray(reordered, event.previousIndex, event.currentIndex);
    this.setMaterials(moduleId, reordered);

    const materialIds = reordered.map(m => m.id);
    this.courseApi.reorderModuleMaterial(this.courseId, moduleId, { materialIds }).subscribe({
      next: (res) => {
        if (res.success && res.data) {
          this.setMaterials(moduleId, [...res.data].sort((a, b) => a.orderIndex - b.orderIndex));
        }
      },
      error: () => {
        this.setMaterials(moduleId, previous);
        this.showToast('Failed to reorder content. Order reverted.');
      }
    });
  }

  // ── Toast (unchanged) ─────────────────────────────────────────────────────

  showToast(message: string): void {
    if (this.toastTimer) clearTimeout(this.toastTimer);
    this.toastMessage.set(message);
    this.toastVisible.set(true);
    this.toastTimer = setTimeout(() => this.toastVisible.set(false), 3000);
  }

  // ── Form helpers ──────────────────────────────────────────────

  get af() { return this.addForm.controls; }
  get uf() { return this.updateForm.controls; }

  // ── Upload modal helpers ──────────────────────────────────────────────────

  get acceptAttr(): string {
    return [
      ...EXT_DOC, ...EXT_IMAGE, ...EXT_AUDIO, ...EXT_VIDEO
    ].join(',');
  }
}
