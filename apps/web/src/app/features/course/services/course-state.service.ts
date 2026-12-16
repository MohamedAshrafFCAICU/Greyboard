import { Injectable,inject } from '@angular/core';
import { Router } from '@angular/router';
import { BehaviorSubject, Observable, map } from 'rxjs';
import { CourseApiService } from '../api/course-api.service';
import {
  CourseInfo, CreateCourseRequest, UserRole, CreateCourseData, DeleteCourseOptions,
  CourseListItemResponse, PaginatedResponse, GetEnrolledCoursesParams,
  GetPublicCoursesParams, GetArchivedCoursesParams,
  JoinCourseRequest,
  CreateModuleRequest,
  ModuleData, UpdateModuleRequest,
  ModuleMaterialData
 } from '../models/course.model';

@Injectable({
  providedIn: 'root'
})
export class CourseStateService {

  private readonly courseApi = inject(CourseApiService);
  private readonly router = inject(Router);

  private courseSubject = new BehaviorSubject<CourseInfo | null>(null);

  course$: Observable<CourseInfo | null> = this.courseSubject.asObservable();

  private courseLoadErrorSubject = new BehaviorSubject<{ status: number; message: string } | null>(null);
  courseLoadError$: Observable<{ status: number; message: string } | null> = this.courseLoadErrorSubject.asObservable();

  userRole$: Observable<UserRole | null> = this.course$.pipe(
    map(course => course?.userRole ?? null)
  );



  private enrolledCoursesSubject = new BehaviorSubject<CourseListItemResponse[]>([]);
  enrolledCourses$: Observable<CourseListItemResponse[]> = this.enrolledCoursesSubject.asObservable();

  private publicCoursesSubject = new BehaviorSubject<PaginatedResponse<CourseListItemResponse> | null>(null);
  publicCourses$: Observable<PaginatedResponse<CourseListItemResponse> | null> = this.publicCoursesSubject.asObservable();

  private archivedCoursesSubject = new BehaviorSubject<CourseListItemResponse[]>([]);
  archivedCourses$: Observable<CourseListItemResponse[]> = this.archivedCoursesSubject.asObservable();

  private modulesSubject = new BehaviorSubject<ModuleData[]>([]);
  modules$ = this.modulesSubject.asObservable();

  private moduleSubject = new BehaviorSubject<ModuleData | null>(null);
  module$ = this.moduleSubject.asObservable();

  private moduleMaterialsSubject = new BehaviorSubject<ModuleMaterialData[]>([]);
  moduleMaterials$ = this.moduleMaterialsSubject.asObservable();


  createCourse(
    courseData: CreateCourseRequest,
    onSuccess?: (data: CreateCourseData) => void,
    onError?: (err: any) => void
  ): void {
    this.courseApi.createCourse(courseData).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          onSuccess?.(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to create course:', err);
        onError?.(err);
      }
    });
  }

  archiveCourse(
    courseId: string,
    onSuccess?: (course: CourseInfo, message: string) => void,
    onError?: (err: any) => void
  ): void {
    this.courseApi.archiveCourse(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.courseSubject.next(response.data);
          onSuccess?.(response.data, response.message || 'Course archived successfully.');
        }
      },
      error: (err) => {
        console.error('Failed to archive course:', err);
        onError?.(err);
      }
    });
  }

  unarchiveCourse(
    courseId: string,
    onSuccess?: (course: CourseInfo, message: string) => void,
    onError?: (err: any) => void
  ): void {
    this.courseApi.unarchiveCourse(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.courseSubject.next(response.data);
          onSuccess?.(response.data, response.message || 'Course unarchived successfully.');
        }
      },
      error: (err) => {
        console.error('Failed to unarchive course:', err);
        onError?.(err);
      }
    });
  }

  joinCourse(
    body: JoinCourseRequest,
    onSuccess?: (message: string) => void,
    onError?: (err: any) => void
  ): void {
    this.courseApi.joinCourse(body).subscribe({
      next: (response) => {
        if (response.success) {
          onSuccess?.(response.message);
        }
      },
      error: (err) => {
        console.error('Failed to join course:', err);
        onError?.(err);
      }
    });
  }

  loadEnrolledCourses(params?: GetEnrolledCoursesParams, silent = false): void {
    this.courseApi.getEnrolledCourses(params).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const sorted = [...response.data].sort(
            (a, b) => new Date(b.enrollmentDate).getTime() - new Date(a.enrollmentDate).getTime()
          );
          this.enrolledCoursesSubject.next(sorted);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load enrolled courses:', err);
          this.enrolledCoursesSubject.next([]);
        }
      }
    });
  }

  loadPublicCourses(params?: GetPublicCoursesParams): void {
    this.courseApi.getPublicCourses(params).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.publicCoursesSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to load public courses:', err);
        this.publicCoursesSubject.next(null);
      }
    });
  }

  loadArchivedCourses(params?: GetArchivedCoursesParams): void {
    this.courseApi.getArchivedCourses(params).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.archivedCoursesSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to load archived courses:', err);
        this.archivedCoursesSubject.next([]);
      }
    });
  }

  loadCourse(id: string, silent = false): void {
    if (!silent) {
      this.courseLoadErrorSubject.next(null);
    }
    this.courseApi.getCourse(id).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.courseLoadErrorSubject.next(null);
          this.courseSubject.next(response.data);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load course:', err);
          this.courseSubject.next(null);
          this.courseLoadErrorSubject.next({
            status: err?.status || 0,
            message: err?.error?.message || 'Unable to access this course.'
          });
        }
      }
    });
  }

  leaveCourse(id: string): void {
    this.courseApi.leaveCourse(id).subscribe({
      next: () => {
        this.clearCourse();
        this.router.navigate(['/courses']);
      },
      error: (err) => {
        console.error('Failed to leave course:', err);
      }
    });
  }

  deleteCourse(
    id: string,
    options?: DeleteCourseOptions,
    onSuccess?: (message: string, courseDeleted: boolean) => void,
    onError?: (err: any) => void
  ): void {
    const isDeletingWholeCourse = options?.deleteCourse ?? true;
    this.courseApi.deleteCourse(id, options).subscribe({
      next: (response) => {
        if (isDeletingWholeCourse) {
          this.clearCourse();
          this.router.navigate(['/courses']);
        } else {
          this.loadCourse(id);
        }
        onSuccess?.(
          response?.message || (isDeletingWholeCourse ? 'Course deleted successfully.' : 'Selected course data removed successfully.'),
          isDeletingWholeCourse
        );
      },
      error: (err) => {
        console.error('Failed to delete course:', err);
        onError?.(err);
      }
    });
  }

  updateCourseState(updated: CourseInfo): void {
    this.courseSubject.next(updated);
  }

  clearCourse(): void {
    this.courseSubject.next(null);
    this.courseLoadErrorSubject.next(null);
  }

  createModule(
    courseId: string,
    moduleData: CreateModuleRequest,
    onSuccess?: (data: ModuleData) => void,
    onError?: (err: any) => void): void
  {
    this.courseApi.createModule(courseId, moduleData).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          onSuccess?.(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to create module:', err);
        onError?.(err);
      }
    });
  }

  loadAllModules(courseId: string, silent = false): void {
    this.courseApi.getAllModules(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.modulesSubject.next(response.data);
        }
      },
      error: (err) => {
        if (!silent) {
          console.error('Failed to load modules:', err);
          this.modulesSubject.next([]);
        }
      }
    });
  }

  loadModuleById(courseId: string, moduleId: string): void {
    this.courseApi.getModuleById(courseId, moduleId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.moduleSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to load module:', err);
        this.moduleSubject.next(null);
      }
    });
  }

  updateModule(
    courseId: string,
    moduleId: string,
    body: UpdateModuleRequest
  ): void {
    this.courseApi.updateModule(courseId, moduleId, body).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const updated = response.data;

          const current = this.modulesSubject.value.map(m =>
            m.moduleId === moduleId ? updated : m
          );

          this.modulesSubject.next(current);
        }
      },
      error: (err) => {
        console.error('Failed to update module:', err);
      }
    });
  }

  deleteModule(courseId: string, moduleId: string): void {
    this.courseApi.deleteModule(courseId, moduleId).subscribe({
      next: (response) => {
        if (response.success) {
          const filtered = this.modulesSubject.value.filter(
            m => m.moduleId !== moduleId
          );

          this.modulesSubject.next(filtered);
        }
      },
      error: (err) => {
        console.error('Failed to delete module:', err);
      }
    });
  }

  reorderModules(courseId: string, moduleIds: string[]): void {
    this.courseApi.reorderModules(courseId, { moduleIds }).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.modulesSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to reorder modules:', err);
      }
    });
  }

  uploadMaterialFile(courseId: string, moduleId: string, file: File): void {
    this.courseApi.uploadMaterialFile(courseId, moduleId, { file }).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          const updated = response.data;

          const current = this.moduleMaterialsSubject.value.concat(updated);

          this.moduleMaterialsSubject.next(current);
        }
      },
      error: (err) => {
        console.error('Failed to upload module material:', err);
      }
    });
  }

  getModuleMaterial(courseId: string, moduleId: string): void {
    this.courseApi.getModuleMaterial(courseId, moduleId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.moduleMaterialsSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to get module material:', err);
      }
    });
  }

  downloadModuleMaterial(courseId: string, moduleId: string, materialId: string): void {
    this.courseApi.downloadModuleMaterial(courseId, moduleId, materialId).subscribe({
      next: (blob) => {
        // aww
      },
      error: (err) => {
        console.error('Failed to download module material:', err);
      }
    });
  }

  deleteModuleMaterial(courseId: string, moduleId: string, materialId: string): void {
    this.courseApi.deleteModuleMaterial(courseId, moduleId, materialId).subscribe({
      next: (response) => {
        if (response.success) {
          const filtered = this.moduleMaterialsSubject.value.filter(
            m => m.id !== materialId
          );

          this.moduleMaterialsSubject.next(filtered);
        }
      },
      error: (err) => {
        console.error('Failed to delete module material:', err);
      }
    });
  }

  reorderModuleMaterial(courseId: string, moduleId: string, materialIds: string[]): void {
    this.courseApi.reorderModuleMaterial(courseId, moduleId, { materialIds }).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.moduleMaterialsSubject.next(response.data);
        }
      },
      error: (err) => {
        console.error('Failed to reorder module materials:', err);
      }
    });
  }


  getAllModulesWithMaterials(courseId: string): void {
    this.courseApi.getAllModulesWithMaterials(courseId).subscribe({
      next: (response) => {
        if (response.success && response.data) {
          this.moduleMaterialsSubject.next(response.data.flatMap(m => m.materials));
        }
      },
      error: (err) => {
        console.error('Failed to get all modules with materials:', err);
      }
    });
  }

}
