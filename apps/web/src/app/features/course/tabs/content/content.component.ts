import { Component, inject, OnInit, OnDestroy, signal, ChangeDetectionStrategy, ChangeDetectorRef, NgZone, ViewChild, ElementRef } from '@angular/core';
import { CommonModule } from '@angular/common';
import { DomSanitizer, SafeResourceUrl } from '@angular/platform-browser';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators, FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { DragDropModule, CdkDragDrop, moveItemInArray } from '@angular/cdk/drag-drop';
import { AutoRefreshService } from '../../../../core/services/auto-refresh.service';
import { DeviceIdentityService } from '../../../../core/services/device-identity.service';
import { environment } from '../../../../../environments/environment';

import { CourseStateService } from '../../services/course-state.service';
import { CourseApiService } from '../../api/course-api.service';
import {
  ModuleData, ModuleMaterialData, UserRole,
  CreateModuleRequest, UpdateModuleRequest
} from '../../models/course.model';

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
  private readonly route          = inject(ActivatedRoute);
  private readonly courseState    = inject(CourseStateService);
  private readonly courseApi      = inject(CourseApiService);
  private readonly fb             = inject(FormBuilder);
  private readonly autoRefresh    = inject(AutoRefreshService);
  private readonly deviceIdentity = inject(DeviceIdentityService);
  private readonly sanitizer      = inject(DomSanitizer);
  private readonly ngZone         = inject(NgZone);
  private readonly cdr            = inject(ChangeDetectorRef);
  private readonly destroy$       = new Subject<void>();

  courseId = '';
  userRole = signal<UserRole | null>(null);
  allowDownloads = signal(false);
  modules  = signal<ModuleData[]>([]);
  expandedModules = signal<Set<string>>(new Set());

  // Per-module materials map: moduleId → sorted MaterialData[]
  materialsMap = signal<Map<string, ModuleMaterialData[]>>(new Map());

  // Loading / error states
  loadingModules = signal(false);
  loadError      = signal('');

  showAddModal    = signal(false);
  addForm!: FormGroup;
  addSubmitting   = signal(false);
  addError        = signal('');
  addSuccess      = signal(false);

  showUpdateModal    = signal(false);
  updateForm!: FormGroup;
  updatingModuleId   = signal('');
  updateSubmitting   = signal(false);
  updateError        = signal('');

  showDeleteModal    = signal(false);
  deletingModule     = signal<ModuleData | null>(null);
  deleteSubmitting   = signal(false);
  deleteError        = signal('');

  showUploadModal      = signal(false);
  uploadPresetModuleId = signal<string | null>(null); // null = free-select
  uploadSelectedFile   = signal<File | null>(null);
  uploadFileError      = signal('');
  uploadModuleError    = signal('');
  uploadSubmitting     = signal(false);
  uploadError          = signal('');
  uploadSelectedModuleId = signal('');
  // plain backing fields for ngModel in the upload modal
  uploadModuleIdValue = '';
  uploadIsDownloadable = false;
  uploadIsScreenProtected = false;

  // Edit restrictions modal (Instructor/Creator)
  showRestrictionsModal = signal(false);
  editingRestrictionTarget = signal<{ moduleId: string; material: ModuleMaterialData } | null>(null);
  editIsDownloadable = false;
  editIsScreenProtected = false;
  restrictionsSubmitting = signal(false);
  restrictionsError = signal('');

  // Protected client required modal (Student in standard browser)
  showProtectedClientModal = signal(false);
  protectedClientMaterial = signal<ModuleMaterialData | null>(null);
  protectedClientNotice = signal('');

  // Secure in-app viewer modal
  @ViewChild('docxHost') docxHost?: ElementRef<HTMLDivElement>;
  showViewerModal = signal(false);
  viewerMaterial = signal<ModuleMaterialData | null>(null);
  viewerType = signal<'pdf' | 'image' | 'video' | 'audio' | 'text' | 'docx' | 'sheet' | 'pptx' | 'unsupported'>('unsupported');
  viewerLoading = signal(false);
  viewerRenderError = signal('');
  viewerSafeUrl = signal<SafeResourceUrl | null>(null);
  viewerRawUrl = signal<string | null>(null);
  viewerTextContent = signal('');
  viewerSheets = signal<{ name: string; rows: string[][] }[]>([]);
  activeSheetIndex = signal(0);
  viewerSlides = signal<{ number: number; title: string; lines: string[]; images: string[] }[]>([]);
  viewerBlurred = signal(false);
  viewerWatermarkTop = signal(22);
  viewerWatermarkLeft = signal(18);
  viewerWatermarkText = signal('');
  recorderBlockedAlert = signal('');

  private viewerBlobUrl: string | null = null;
  private watermarkTimer: ReturnType<typeof setInterval> | null = null;
  private blurTimer: ReturnType<typeof setTimeout> | null = null;
  private removeRecorderListener: (() => void) | null = null;
  private keydownHandler: ((e: KeyboardEvent) => void) | null = null;

  showDeleteMaterialModal  = signal(false);
  deletingMaterial         = signal<{ material: ModuleMaterialData; moduleId: string } | null>(null);
  deleteMaterialSubmitting = signal(false);
  deleteMaterialError      = signal('');

  downloadingIds = signal<Set<string>>(new Set());
  viewingIds = signal<Set<string>>(new Set());

  toastMessage = signal('');
  toastVisible = signal(false);
  private toastTimer: ReturnType<typeof setTimeout> | null = null;

  readonly formatFileSize = formatFileSize;
  readonly fileIconClass  = fileIconClass;

  ngOnInit(): void {
    this.courseId = this.route.snapshot.parent?.paramMap.get('id') ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.courseState.course$
      .pipe(takeUntil(this.destroy$))
      .subscribe(course => this.allowDownloads.set(!!course?.allowDownloads));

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
    this.closeViewerModal();
    this.destroy$.next();
    this.destroy$.complete();
    if (this.toastTimer) clearTimeout(this.toastTimer);
  }

  get isProtectedDesktop(): boolean {
    return this.deviceIdentity.isProtectedDesktop();
  }

  get desktopInstallerUrl(): string {
    return `${environment.apiUrl.replace(/\/api\/?$/, '')}/downloads/Greyboard-Desktop-Setup.exe`;
  }

  get isCreator(): boolean {
    return this.userRole() === 'Creator';
  }

  get isCreatorOrInstructor(): boolean {
    return this.userRole() === 'Creator' || this.userRole() === 'Instructor';
  }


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


  openUploadModal(presetModuleId: string | null = null): void {
    this.uploadPresetModuleId.set(presetModuleId);
    this.uploadSelectedModuleId.set(presetModuleId ?? '');
    this.uploadModuleIdValue = presetModuleId ?? '';
    this.uploadIsDownloadable = this.allowDownloads();
    this.uploadIsScreenProtected = false;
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

    this.courseApi.uploadMaterialFile(this.courseId, moduleId, {
      file,
      isDownloadable: this.uploadIsDownloadable,
      isScreenProtected: this.uploadIsScreenProtected
    }).subscribe({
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


  openRestrictionsModal(moduleId: string, material: ModuleMaterialData): void {
    this.editingRestrictionTarget.set({ moduleId, material });
    this.editIsDownloadable = !!material.isDownloadable;
    this.editIsScreenProtected = !!material.isScreenProtected;
    this.restrictionsError.set('');
    this.showRestrictionsModal.set(true);
  }

  closeRestrictionsModal(): void {
    if (this.restrictionsSubmitting()) return;
    this.showRestrictionsModal.set(false);
    this.editingRestrictionTarget.set(null);
  }

  saveRestrictions(): void {
    const target = this.editingRestrictionTarget();
    if (!target || this.restrictionsSubmitting()) return;

    this.restrictionsSubmitting.set(true);
    this.restrictionsError.set('');

    this.courseApi.updateMaterialRestrictions(
      this.courseId,
      target.moduleId,
      target.material.id,
      {
        isDownloadable: this.editIsDownloadable,
        isScreenProtected: this.editIsScreenProtected
      }
    ).subscribe({
      next: (res) => {
        this.restrictionsSubmitting.set(false);
        if (res.success && res.data) {
          const updated = this.getMaterials(target.moduleId).map(m =>
            m.id === res.data!.id ? res.data! : m
          );
          this.setMaterials(target.moduleId, updated);
          this.closeRestrictionsModal();
          this.showToast('Content restrictions updated.');
        } else {
          this.restrictionsError.set(res.message || 'Failed to update restrictions.');
        }
      },
      error: (err) => {
        this.restrictionsSubmitting.set(false);
        this.restrictionsError.set(err?.error?.message || 'Failed to update restrictions.');
      }
    });
  }

  downloadMaterial(moduleId: string, material: ModuleMaterialData): void {
    if (!this.isCreatorOrInstructor && !material.isDownloadable) {
      this.showToast('Downloading is disabled for this content by the instructor.');
      return;
    }

    if (!this.isCreatorOrInstructor && material.isScreenProtected && !this.isProtectedDesktop) {
      this.openProtectedClientModal(material);
      return;
    }

    const ids = new Set(this.downloadingIds());
    ids.add(material.id);
    this.downloadingIds.set(ids);

    this.courseApi.downloadModuleMaterial(this.courseId, moduleId, material.id, 'download').subscribe({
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
      error: (err) => {
        const updated = new Set(this.downloadingIds());
        updated.delete(material.id);
        this.downloadingIds.set(updated);
        if (err?.status === 403) {
          this.showToast('Downloading is restricted for this content.');
        }
      }
    });
  }

  isDownloading(materialId: string): boolean {
    return this.downloadingIds().has(materialId);
  }

  isViewing(materialId: string): boolean {
    return this.viewingIds().has(materialId);
  }

  async viewMaterial(moduleId: string, material: ModuleMaterialData): Promise<void> {
    this.recorderBlockedAlert.set('');

    if (!this.isCreatorOrInstructor && material.isScreenProtected) {
      if (!this.isProtectedDesktop) {
        this.openProtectedClientModal(material);
        return;
      }

      // Inside Electron Desktop: immediately scan for Snipping Tool / OBS / etc. before loading
      try {
        const check = await window.greyboardDesktop?.checkRecorders?.();
        if (check?.processName) {
          this.recorderBlockedAlert.set(
            `Blocked: "${check.processName}" is currently running. Close all screen capture/recording tools (Snipping Tool, OBS, Game Bar, etc.) to view this protected file.`
          );
          this.cdr.markForCheck();
          return;
        }
      } catch {
        // Continue to server check
      }
    }

    const ids = new Set(this.viewingIds());
    ids.add(material.id);
    this.viewingIds.set(ids);

    this.courseApi.downloadModuleMaterial(this.courseId, moduleId, material.id, 'view').subscribe({
      next: async (blob) => {
        const ext = material.fileExtension.toLowerCase().replace('.', '');
        const mimeMap: Record<string, string> = {
          pdf: 'application/pdf',
          txt: 'text/plain',
          jpg: 'image/jpeg', jpeg: 'image/jpeg',
          png: 'image/png', gif: 'image/gif', webp: 'image/webp',
          mp3: 'audio/mpeg', wav: 'audio/wav', aac: 'audio/aac',
          mp4: 'video/mp4', mov: 'video/quicktime', mkv: 'video/x-matroska', avi: 'video/x-msvideo'
        };
        const mimeType = mimeMap[ext] || blob.type || 'application/octet-stream';
        const cleanBlob = new Blob([blob], { type: mimeType });

        const updated = new Set(this.viewingIds());
        updated.delete(material.id);
        this.viewingIds.set(updated);

        // Use secure in-app viewer for students (and for any protected/view-only file or Office document)
        const officeExts = ['docx', 'xlsx', 'xls', 'csv', 'pptx'];
        const shouldUseInAppViewer =
          !this.isCreatorOrInstructor ||
          material.isScreenProtected ||
          !material.isDownloadable ||
          officeExts.includes(ext);

        if (shouldUseInAppViewer) {
          await this.openSecureViewer(material, ext, cleanBlob);
        } else {
          const url = URL.createObjectURL(cleanBlob);
          const previewable = ['pdf', 'png', 'jpg', 'jpeg', 'gif', 'webp', 'txt', 'mp3', 'wav', 'mp4', 'mov'].includes(ext);
          if (previewable) {
            window.open(url, '_blank');
            setTimeout(() => URL.revokeObjectURL(url), 15000);
          } else {
            const a = document.createElement('a');
            a.href = url;
            a.download = material.fileName;
            a.click();
            URL.revokeObjectURL(url);
          }
        }

        this.cdr.markForCheck();
      },
      error: (err) => {
        const updated = new Set(this.viewingIds());
        updated.delete(material.id);
        this.viewingIds.set(updated);
        if (err?.status === 403 && material.isScreenProtected && !this.isProtectedDesktop) {
          this.openProtectedClientModal(material);
        } else {
          this.showToast('Unable to open this file.');
        }
        this.cdr.markForCheck();
      }
    });
  }

  private async openSecureViewer(material: ModuleMaterialData, ext: string, blob: Blob): Promise<void> {
    this.closeViewerModal();

    this.viewerMaterial.set(material);
    this.viewerBlurred.set(false);
    this.viewerLoading.set(false);
    this.viewerRenderError.set('');
    this.viewerTextContent.set('');
    this.viewerSheets.set([]);
    this.activeSheetIndex.set(0);
    this.viewerSlides.set([]);

    const fullName = localStorage.getItem('userFullName') || sessionStorage.getItem('userFullName') || 'Greyboard Student';
    const email = localStorage.getItem('email') || sessionStorage.getItem('email') || '';
    this.viewerWatermarkText.set(`${fullName}${email ? ' · ' + email : ''}`);

    const textExts = ['txt', 'md', 'json', 'xml', 'py', 'java', 'cpp', 'c', 'cs', 'js', 'ts', 'html', 'css', 'sql'];
    let pendingDocxBlob: Blob | null = null;
    let pendingSheetBlob: Blob | null = null;
    let pendingPptxBlob: Blob | null = null;

    if (textExts.includes(ext)) {
      this.viewerType.set('text');
      this.viewerTextContent.set(await blob.text());
    } else if (ext === 'pdf') {
      this.viewerType.set('pdf');
      const url = URL.createObjectURL(blob);
      this.viewerBlobUrl = url;
      this.viewerRawUrl.set(url);
      this.viewerSafeUrl.set(this.sanitizer.bypassSecurityTrustResourceUrl(`${url}#toolbar=0&navpanes=0&scrollbar=1`));
    } else if (['png', 'jpg', 'jpeg', 'gif', 'webp'].includes(ext)) {
      this.viewerType.set('image');
      const url = URL.createObjectURL(blob);
      this.viewerBlobUrl = url;
      this.viewerRawUrl.set(url);
      this.viewerSafeUrl.set(this.sanitizer.bypassSecurityTrustResourceUrl(url));
    } else if (['mp4', 'mov', 'avi', 'mkv'].includes(ext)) {
      this.viewerType.set('video');
      const url = URL.createObjectURL(blob);
      this.viewerBlobUrl = url;
      this.viewerRawUrl.set(url);
      this.viewerSafeUrl.set(this.sanitizer.bypassSecurityTrustResourceUrl(url));
    } else if (['mp3', 'wav', 'aac'].includes(ext)) {
      this.viewerType.set('audio');
      const url = URL.createObjectURL(blob);
      this.viewerBlobUrl = url;
      this.viewerRawUrl.set(url);
      this.viewerSafeUrl.set(this.sanitizer.bypassSecurityTrustResourceUrl(url));
    } else if (ext === 'docx') {
      this.viewerType.set('docx');
      this.viewerLoading.set(true);
      pendingDocxBlob = blob;
    } else if (['xlsx', 'xls', 'csv'].includes(ext)) {
      this.viewerType.set('sheet');
      this.viewerLoading.set(true);
      pendingSheetBlob = blob;
    } else if (ext === 'pptx') {
      this.viewerType.set('pptx');
      this.viewerLoading.set(true);
      pendingPptxBlob = blob;
    } else {
      this.viewerType.set('unsupported');
    }

    this.showViewerModal.set(true);
    this.cdr.detectChanges();

    // Move watermark periodically when screen protection is enabled
    if (material.isScreenProtected) {
      this.watermarkTimer = setInterval(() => {
        this.viewerWatermarkTop.set(14 + Math.floor(Math.random() * 64));
        this.viewerWatermarkLeft.set(10 + Math.floor(Math.random() * 52));
        this.cdr.markForCheck();
      }, 4500);
    }

    // Block PrintScreen / Ctrl+S / Ctrl+P / Ctrl+Shift+S while viewing restricted material
    if (!this.isCreatorOrInstructor && (!material.isDownloadable || material.isScreenProtected)) {
      this.keydownHandler = (e: KeyboardEvent) => {
        const key = e.key.toLowerCase();
        const isSaveOrPrint = (e.ctrlKey || e.metaKey) && (key === 's' || key === 'p');
        const isPrintScreen = e.key === 'PrintScreen' || (e.shiftKey && e.metaKey && key === 's');
        if (isSaveOrPrint || isPrintScreen) {
          e.preventDefault();
          e.stopPropagation();
          if (isPrintScreen) {
            this.ngZone.run(() => {
              this.viewerBlurred.set(true);
              if (this.blurTimer) clearTimeout(this.blurTimer);
              this.blurTimer = setTimeout(() => {
                this.viewerBlurred.set(false);
                this.cdr.markForCheck();
              }, 2000);
              this.cdr.markForCheck();
            });
          }
        }
      };
      window.addEventListener('keydown', this.keydownHandler, true);
    }

    // Live OS screen-capture / Snipping Tool / OBS detection inside Electron Desktop
    if (this.isProtectedDesktop && material.isScreenProtected && !this.isCreatorOrInstructor) {
      if (window.greyboardDesktop?.onRecorderDetected) {
        this.removeRecorderListener = window.greyboardDesktop.onRecorderDetected((payload) => {
          this.ngZone.run(() => {
            const proc = payload?.processName || 'Screen capture tool';
            this.closeViewerModal();
            this.recorderBlockedAlert.set(
              `Protected viewer closed automatically: "${proc}" was detected running. Please close it before reopening this file.`
            );
            this.cdr.markForCheck();
          });
        });
      }
      const activate = window.greyboardDesktop?.setProtectionActive ?? window.greyboardDesktop?.setMeetingActive;
      activate?.(true);
    }

    // Render Office documents client-side after the viewer container is mounted
    if (pendingDocxBlob) {
      await this.renderDocxBlob(pendingDocxBlob);
    } else if (pendingSheetBlob) {
      await this.renderSpreadsheetBlob(pendingSheetBlob);
    } else if (pendingPptxBlob) {
      await this.renderPptxBlob(pendingPptxBlob);
    }
  }

  private async renderDocxBlob(blob: Blob): Promise<void> {
    try {
      const container = this.docxHost?.nativeElement;
      if (!container) {
        this.viewerRenderError.set('Unable to initialize document preview container.');
        return;
      }
      container.innerHTML = '';
      const docxPreview = await import('docx-preview');
      await docxPreview.renderAsync(blob, container, undefined, {
        className: 'greyboard-docx',
        inWrapper: true,
        ignoreWidth: false,
        ignoreHeight: false,
        breakPages: true,
        renderHeaders: true,
        renderFooters: true,
        useBase64URL: true
      });

      // Ensure hyperlinks inside the rendered Word document open safely in a new tab (or external browser in Desktop App)
      container.querySelectorAll<HTMLAnchorElement>('a[href]').forEach((anchor) => {
        const href = anchor.getAttribute('href')?.trim() || '';
        if (!href || href.startsWith('#')) return;
        anchor.setAttribute('target', '_blank');
        anchor.setAttribute('rel', 'noopener noreferrer');
        anchor.style.cursor = 'pointer';
        anchor.addEventListener('click', (event) => {
          if (this.isProtectedDesktop && window.greyboardDesktop?.openExternalUrl && /^https?:\/\//i.test(href)) {
            event.preventDefault();
            window.greyboardDesktop.openExternalUrl(href);
          }
        });
      });
    } catch (err) {
      console.error('Failed to render DOCX:', err);
      this.viewerRenderError.set('Could not render this Word document preview. The file may be corrupted or password-protected.');
    } finally {
      this.viewerLoading.set(false);
      this.cdr.markForCheck();
    }
  }

  private async renderSpreadsheetBlob(blob: Blob): Promise<void> {
    try {
      const XLSX = await import('xlsx');
      const data = await blob.arrayBuffer();
      const workbook = XLSX.read(data, { type: 'array' });
      const sheets = workbook.SheetNames.map((name) => {
        const sheet = workbook.Sheets[name];
        const rawRows = XLSX.utils.sheet_to_json<unknown[]>(sheet, { header: 1, defval: '' });
        const rows = rawRows.map((row) =>
          (Array.isArray(row) ? row : [row]).map((cell) => (cell === null || cell === undefined ? '' : String(cell)))
        );
        return { name, rows };
      });
      this.viewerSheets.set(sheets);
      this.activeSheetIndex.set(0);
    } catch (err) {
      console.error('Failed to render spreadsheet:', err);
      this.viewerRenderError.set('Could not render this spreadsheet preview.');
    } finally {
      this.viewerLoading.set(false);
      this.cdr.markForCheck();
    }
  }

  private async renderPptxBlob(blob: Blob): Promise<void> {
    try {
      const JSZipModule = await import('jszip');
      const JSZip = JSZipModule.default ?? JSZipModule;
      const zip = await JSZip.loadAsync(await blob.arrayBuffer());

      const slideFiles = Object.keys(zip.files)
        .filter((name) => /^ppt\/slides\/slide\d+\.xml$/i.test(name))
        .sort((a, b) => {
          const numA = parseInt(a.match(/slide(\d+)\.xml$/i)?.[1] || '0', 10);
          const numB = parseInt(b.match(/slide(\d+)\.xml$/i)?.[1] || '0', 10);
          return numA - numB;
        });

      const parser = new DOMParser();
      const slides: { number: number; title: string; lines: string[]; images: string[] }[] = [];

      for (let i = 0; i < slideFiles.length; i++) {
        const slidePath = slideFiles[i];
        const xmlText = await zip.files[slidePath].async('text');
        const doc = parser.parseFromString(xmlText, 'application/xml');

        const paragraphs = Array.from(doc.getElementsByTagNameNS('*', 'p'));
        const lines: string[] = [];
        for (const p of paragraphs) {
          const texts = Array.from(p.getElementsByTagNameNS('*', 't'))
            .map((t) => t.textContent || '')
            .join('')
            .trim();
          if (texts) lines.push(texts);
        }

        // Extract embedded images referenced by this slide's .rels file
        const images: string[] = [];
        const slideFileName = slidePath.split('/').pop()!;
        const relsPath = `ppt/slides/_rels/${slideFileName}.rels`;
        if (zip.files[relsPath]) {
          const relsXml = await zip.files[relsPath].async('text');
          const relsDoc = parser.parseFromString(relsXml, 'application/xml');
          const rels = Array.from(relsDoc.getElementsByTagName('Relationship'));
          for (const rel of rels) {
            const type = rel.getAttribute('Type') || '';
            const target = rel.getAttribute('Target') || '';
            if (!type.endsWith('/image') || !target) continue;

            const normalizedTarget = target.replace(/^(\.\.\/)+/, 'ppt/').replace(/^\/+/, '');
            const mediaEntry = zip.files[normalizedTarget];
            if (!mediaEntry) continue;

            const imgExt = normalizedTarget.split('.').pop()?.toLowerCase() || '';
            const imgMimeMap: Record<string, string> = {
              png: 'image/png',
              jpg: 'image/jpeg',
              jpeg: 'image/jpeg',
              gif: 'image/gif',
              webp: 'image/webp',
              svg: 'image/svg+xml'
            };
            const imgMime = imgMimeMap[imgExt];
            if (!imgMime) continue;

            const b64 = await mediaEntry.async('base64');
            images.push(`data:${imgMime};base64,${b64}`);
          }
        }

        const title = lines.length > 0 ? lines[0] : `Slide ${i + 1}`;
        const bodyLines = lines.length > 1 ? lines.slice(1) : [];
        slides.push({ number: i + 1, title, lines: bodyLines, images });
      }

      this.viewerSlides.set(slides);
      if (slides.length === 0) {
        this.viewerRenderError.set('No slides were found in this presentation.');
      }
    } catch (err) {
      console.error('Failed to render PPTX:', err);
      this.viewerRenderError.set('Could not render this PowerPoint presentation preview.');
    } finally {
      this.viewerLoading.set(false);
      this.cdr.markForCheck();
    }
  }

  closeViewerModal(): void {
    this.showViewerModal.set(false);
    this.viewerMaterial.set(null);
    this.viewerSafeUrl.set(null);
    this.viewerRawUrl.set(null);
    this.viewerTextContent.set('');
    this.viewerSheets.set([]);
    this.activeSheetIndex.set(0);
    this.viewerSlides.set([]);
    this.viewerLoading.set(false);
    this.viewerRenderError.set('');
    this.viewerBlurred.set(false);
    if (this.docxHost?.nativeElement) {
      this.docxHost.nativeElement.innerHTML = '';
    }

    if (this.viewerBlobUrl) {
      URL.revokeObjectURL(this.viewerBlobUrl);
      this.viewerBlobUrl = null;
    }
    if (this.watermarkTimer) {
      clearInterval(this.watermarkTimer);
      this.watermarkTimer = null;
    }
    if (this.blurTimer) {
      clearTimeout(this.blurTimer);
      this.blurTimer = null;
    }
    if (this.keydownHandler) {
      window.removeEventListener('keydown', this.keydownHandler, true);
      this.keydownHandler = null;
    }
    if (this.removeRecorderListener) {
      this.removeRecorderListener();
      this.removeRecorderListener = null;
    }
    if (this.isProtectedDesktop) {
      const activate = window.greyboardDesktop?.setProtectionActive ?? window.greyboardDesktop?.setMeetingActive;
      activate?.(false);
    }
  }

  openProtectedClientModal(material: ModuleMaterialData): void {
    this.protectedClientMaterial.set(material);
    this.protectedClientNotice.set('');
    this.showProtectedClientModal.set(true);
    this.cdr.markForCheck();
  }

  closeProtectedClientModal(): void {
    this.showProtectedClientModal.set(false);
    this.protectedClientMaterial.set(null);
    this.protectedClientNotice.set('');
  }

  launchInDesktopApp(): void {
    const targetUrl = window.location.href;
    const deepLink = `greyboard://join?url=${encodeURIComponent(targetUrl)}`;
    this.protectedClientNotice.set('');

    let blurred = false;
    const onBlur = () => { blurred = true; };
    window.addEventListener('blur', onBlur, { once: true });

    window.location.href = deepLink;

    setTimeout(() => {
      window.removeEventListener('blur', onBlur);
      if (!blurred) {
        this.protectedClientNotice.set(
          'Greyboard Desktop App did not open. Download and install it first using the button below, or open this content in the Greyboard Mobile App.'
        );
        this.cdr.markForCheck();
      }
    }, 1800);
  }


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


  showToast(message: string): void {
    if (this.toastTimer) clearTimeout(this.toastTimer);
    this.toastMessage.set(message);
    this.toastVisible.set(true);
    this.toastTimer = setTimeout(() => this.toastVisible.set(false), 3000);
  }


  get af() { return this.addForm.controls; }
  get uf() { return this.updateForm.controls; }


  get acceptAttr(): string {
    return [
      ...EXT_DOC, ...EXT_IMAGE, ...EXT_AUDIO, ...EXT_VIDEO
    ].join(',');
  }
}
