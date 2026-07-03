import {
  Component, OnInit, OnDestroy, inject, signal, ChangeDetectionStrategy, ChangeDetectorRef
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Subject, takeUntil } from 'rxjs';
import { CdkDragDrop, moveItemInArray, CdkDropList, CdkDrag, CdkDragHandle } from '@angular/cdk/drag-drop';

import { GradesStateService } from '../../services/grades-state.service';
import { CourseStateService } from '../../services/course-state.service';
import { GradeItem, StudentGradeRow, GradebookData } from '../../models/grades.model';
import { UserRole } from '../../models/course.model';
import { NotificationService } from '../../../../shared/services/notification.service';

@Component({
  selector: 'app-grades',
  standalone: true,
  imports: [CommonModule, FormsModule, CdkDropList, CdkDrag, CdkDragHandle],
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './grades.component.html',
  styleUrl: './grades.component.css'
})
export class GradesComponent implements OnInit, OnDestroy {
  private readonly route = inject(ActivatedRoute);
  private readonly gradesState = inject(GradesStateService);
  private readonly courseState = inject(CourseStateService);
  private readonly notif = inject(NotificationService);
  private readonly cdr = inject(ChangeDetectorRef);
  private readonly destroy$ = new Subject<void>();

  courseId = '';
  userRole = signal<UserRole | null>(null);
  gradeItems = signal<GradeItem[]>([]);

  readonly gradebook$ = this.gradesState.gradebook$;
  readonly loading$ = this.gradesState.loading$;
  readonly error$ = this.gradesState.error$;
  readonly success$ = this.gradesState.success$;

  // ── Inline editing state ────────────────────────────────────────────────
  editingCell = signal<{ gradeItemId: string; studentUserId: string } | null>(null);
  editingScore = signal<number | null>(null);
  savingCell = signal(false);

  // ── Total points editing ────────────────────────────────────────────────
  editingTotalPoints = signal<string | null>(null); // gradeItemId being edited
  editingTotalPointsValue = signal<number | null>(null);

  // ── Drag & Drop tracking ────────────────────────────────────────────────
  draggingColumnId = signal<string | null>(null);

  // ── Import modal ────────────────────────────────────────────────────────
  showImportModal = signal(false);
  importFile = signal<File | null>(null);
  importing = signal(false);

  get isInstructor(): boolean {
    const role = this.userRole();
    return role === 'Creator' || role === 'Instructor';
  }

  ngOnInit(): void {
    this.courseId = this.route.snapshot.paramMap.get('id')
      ?? this.route.parent?.snapshot.paramMap.get('id')
      ?? '';

    this.courseState.userRole$
      .pipe(takeUntil(this.destroy$))
      .subscribe(role => this.userRole.set(role));

    this.gradesState.success$
      .pipe(takeUntil(this.destroy$))
      .subscribe(msg => {
        if (msg) {
          this.notif.success(msg);
          this.gradesState.clearSuccess();
        }
      });

    this.gradebook$
      .pipe(takeUntil(this.destroy$))
      .subscribe(res => {
        if (res?.data) {
          this.gradeItems.set(res.data.gradeItems);
        }
      });

    this.gradesState.loadGradebook(this.courseId);
  }

  ngOnDestroy(): void {
    this.gradesState.clearGradebook();
    this.gradesState.clearError();
    this.gradesState.clearSuccess();
    this.destroy$.next();
    this.destroy$.complete();
  }

  // ── Helpers ───────────────────────────────────────────────────────────

  getInitials(name: string): string {
    return name.split(' ').slice(0, 2).map(n => n[0]?.toUpperCase() ?? '').join('');
  }

  avatarColor(name: string): string {
    const colors = ['#374151', '#1d4ed8', '#6d28d9', '#0f766e', '#b45309', '#be185d', '#15803d', '#c2410c'];
    let hash = 0;
    for (let i = 0; i < name.length; i++) hash = name.charCodeAt(i) + ((hash << 5) - hash);
    return colors[Math.abs(hash) % colors.length];
  }

  getStudentScore(student: StudentGradeRow, gradeItemId: string): number | null {
    return student.grades[gradeItemId] ?? null;
  }

  getScoreDisplay(student: StudentGradeRow, gradeItemId: string): string {
    const score = this.getStudentScore(student, gradeItemId);
    return score !== null && score !== undefined ? String(score) : '-';
  }

  getScoreColorClass(score: number | null, totalPoints: number): string {
    if (score === null || score === undefined) return '';
    const pct = (score / totalPoints) * 100;
    if (pct >= 80) return 'score-high';
    if (pct >= 60) return 'score-mid';
    return 'score-low';
  }

  getPercentageColorClass(pct: number): string {
    if (pct >= 80) return 'pct-high';
    if (pct >= 60) return 'pct-mid';
    return 'pct-low';
  }

  getTypeIcon(type: string): string {
    switch (type) {
      case 'Assignment': return 'fa-solid fa-file-lines';
      case 'Quiz': return 'fa-solid fa-clipboard-question';
      case 'Attendance': return 'fa-solid fa-user-check';
      case 'External': return 'fa-solid fa-file-import';
      default: return 'fa-solid fa-star';
    }
  }

  sortedGradeItems(items: GradeItem[]): GradeItem[] {
    return [...items].sort((a, b) => a.orderIndex - b.orderIndex);
  }

  // ── Cell editing ──────────────────────────────────────────────────────

  startEditCell(gradeItemId: string, studentUserId: string, currentScore: number | null): void {
    if (!this.isInstructor) return;
    this.editingCell.set({ gradeItemId, studentUserId });
    this.editingScore.set(currentScore ?? 0);
  }

  cancelEditCell(): void {
    this.editingCell.set(null);
    this.editingScore.set(null);
  }

  saveEditCell(): void {
    const cell = this.editingCell();
    const score = this.editingScore();
    if (!cell || score === null || score === undefined) return;

    // Validate score boundaries (0 - totalPoints or 2147483647 max)
    const item = this.gradeItems().find(i => i.gradeItemId === cell.gradeItemId);
    const maxPoints = item?.totalPoints ?? 2147483647;

    if (score < -2147483647) {
      this.notif.error('Score is too small.');
      return;
    }
    if (score > maxPoints) {
      this.notif.error(`Score cannot exceed the maximum points allowed (${maxPoints}).`);
      return;
    }
    if (score > 2147483647) {
      this.notif.error('Score is too large.');
      return;
    }

    this.savingCell.set(true);
    this.gradesState.assignGradeByStudent(
      this.courseId,
      cell.gradeItemId,
      cell.studentUserId,
      score
    );
    this.editingCell.set(null);
    this.editingScore.set(null);
    this.savingCell.set(false);
  }

  isEditingCell(gradeItemId: string, studentUserId: string): boolean {
    const cell = this.editingCell();
    return cell?.gradeItemId === gradeItemId && cell?.studentUserId === studentUserId;
  }

  // ── Total points editing ──────────────────────────────────────────────

  startEditTotalPoints(gradeItemId: string, currentPoints: number): void {
    if (!this.isInstructor) return;
    this.editingTotalPoints.set(gradeItemId);
    this.editingTotalPointsValue.set(currentPoints);
  }

  cancelEditTotalPoints(): void {
    this.editingTotalPoints.set(null);
    this.editingTotalPointsValue.set(null);
  }

  saveEditTotalPoints(): void {
    const id = this.editingTotalPoints();
    const val = this.editingTotalPointsValue();
    if (!id || val === null || val === undefined) return;

    if (val <= 0) {
      this.notif.error('Total points must be greater than 0.');
      return;
    }
    if (val > 2147483647) {
      this.notif.error('Total points is too large.');
      return;
    }

    this.gradesState.updateTotalPoints(this.courseId, id, val);
    this.editingTotalPoints.set(null);
    this.editingTotalPointsValue.set(null);
  }

  // ── Download ──────────────────────────────────────────────────────────

  downloadGradebook(): void {
    this.gradesState.downloadGradebook(this.courseId);
  }

  // ── Import ────────────────────────────────────────────────────────────

  openImportModal(): void {
    this.showImportModal.set(true);
    this.importFile.set(null);
  }

  closeImportModal(): void {
    this.showImportModal.set(false);
    this.importFile.set(null);
  }

  onImportFileSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    if (input.files && input.files.length > 0) {
      this.importFile.set(input.files[0]);
    }
  }

  submitImport(): void {
    const file = this.importFile();
    if (!file) return;
    this.importing.set(true);
    this.gradesState.importExternalGrades(this.courseId, file);

    // Listen for loading to finish
    const sub = this.loading$.subscribe(loading => {
      if (!loading) {
        this.importing.set(false);
        this.closeImportModal();
        sub.unsubscribe();
      }
    });
  }

  // ── Column move ───────────────────────────────────────────────────────

  onColumnDragStart(gradeItemId: string): void {
    if (this.isInstructor) {
      this.draggingColumnId.set(gradeItemId);
    }
  }

  onColumnDragEnd(): void {
    this.draggingColumnId.set(null);
  }

  onColumnDrop(event: CdkDragDrop<GradeItem[]>, items: GradeItem[]): void {
    this.draggingColumnId.set(null);
    if (!this.isInstructor || event.previousIndex === event.currentIndex) return;
    
    const sorted = this.sortedGradeItems(items);
    moveItemInArray(sorted, event.previousIndex, event.currentIndex);
    
    sorted.forEach((item, i) => {
      item.orderIndex = i;
    });
    
    const updated = sorted.map((item, i) => ({
      gradeItemId: item.gradeItemId,
      orderIndex: i
    }));
    
    this.gradesState.reorderGradeItems(this.courseId, updated);
  }



  // ── Keyboard helpers ──────────────────────────────────────────────────

  onCellKeydown(event: KeyboardEvent): void {
    if (event.key === 'Enter') {
      event.preventDefault();
      this.saveEditCell();
    } else if (event.key === 'Escape') {
      this.cancelEditCell();
    }
  }

  onTotalPointsKeydown(event: KeyboardEvent): void {
    if (event.key === 'Enter') {
      event.preventDefault();
      this.saveEditTotalPoints();
    } else if (event.key === 'Escape') {
      this.cancelEditTotalPoints();
    }
  }
}
