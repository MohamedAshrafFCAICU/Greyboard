import { ApiResponse } from './course.model';

// ── Grade Item (column in gradebook) ────────────────────────────────────

export interface GradeItem {
  gradeItemId: string;
  name: string;
  totalPoints: number;
  orderIndex: number;
  type: 'Assignment' | 'Quiz' | 'Attendance' | 'External';
  isPublished?: boolean;
  assignmentId: string | null;
  quizId: string | null;
  attendanceId: string | null;
}

// ── Student row in gradebook ────────────────────────────────────────────

export interface StudentGradeRow {
  studentUserId: string;
  studentIdInCourse: string;
  fullName: string;
  grades: Record<string, number | null>;   // gradeItemId → score
  totalScore: number;
  totalPercentage: number;
}

// ── Full gradebook response ─────────────────────────────────────────────

export interface GradebookData {
  gradeItems: GradeItem[];
  students: StudentGradeRow[];
  totalMaxPoints: number;
}

// ── Request bodies ──────────────────────────────────────────────────────

export interface GradeScoreRequest {
  score: number;
}

export interface UpdateTotalPointsRequest {
  totalPoints: number;
}

export interface ReorderGradeItemEntry {
  gradeItemId: string;
  orderIndex: number;
}

export interface ReorderGradeItemsRequest {
  items: ReorderGradeItemEntry[];
}

// ── Response type aliases ───────────────────────────────────────────────

export type GetGradebookResponse = ApiResponse<GradebookData>;
export type GradeActionResponse = ApiResponse<{}>;
