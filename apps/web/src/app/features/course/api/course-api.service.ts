import { Injectable,inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import {
  ApiResponse, CourseInfo, UpdateCourseRequest, 
  CreateCourseRequest, CreateCourseData, DeleteCourseOptions,
  GetEnrolledCoursesParams, CourseListItemResponse,
  GetPublicCoursesParams, GetArchivedCoursesParams,
  PaginatedResponse, JoinCourseRequest, 
  CreateModuleRequest, CreateModuleResponse,
  GetAllModulesResponse, GetModuleByIdResponse,
  UpdateModuleRequest, UpdateModuleResponse,
  DeleteModuleResponse, ReorderModulesRequest,
  ReorderModulesResponse, CourseEnrollmentsResponse,
  WaitingListResponse, RespondToEnrollmentRequest,
  RespondToEnrollmentsBulkRequest, RespondToEnrollmentsBulkResponse,
  ManageEnrollmentRequest,
  UploadModuleMaterialRequest, UploadModuleMaterialResponse,
  UpdateMaterialRestrictionsRequest,
  GetModuleMaterialResponse, DeleteModuleMaterialResponse,
  ReorderMaterialResponse, ReorderMaterialRequest,
  ModuleMaterialData,
  ModuleData,
  GetAllModulesWithMaterialsResponse
} from '../models/course.model';

@Injectable({
  providedIn: 'root'
})
export class CourseApiService {
  private baseUrl = `${environment.apiUrl}/Course`;

  private readonly http = inject(HttpClient);

  getCourse(id: string): Observable<ApiResponse<CourseInfo>> {
    return this.http.get<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}`);
  }

  updateCourse(id: string, body: FormData | UpdateCourseRequest): Observable<ApiResponse<CourseInfo>> {
    return this.http.put<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}`, body);
  }

  archiveCourse(id: string): Observable<ApiResponse<CourseInfo>> {
    return this.http.post<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}/archive`, null);
  }

  unarchiveCourse(id: string): Observable<ApiResponse<CourseInfo>> {
    return this.http.post<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}/unarchive`, null);
  }

  leaveCourse(id: string): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/${id}/leave`, null);
  }

  deleteCourse(id: string, options?: DeleteCourseOptions): Observable<ApiResponse> {
    let params = new HttpParams();
    if (options) {
      params = params
        .set('deleteCourse', String(options.deleteCourse))
        .set('deleteAnnouncements', String(options.deleteAnnouncements))
        .set('deleteClasswork', String(options.deleteClasswork))
        .set('deleteContent', String(options.deleteContent))
        .set('deletePeople', String(options.deletePeople))
        .set('deleteCalendar', String(options.deleteCalendar))
        .set('deleteGrades', String(options.deleteGrades))
        .set('deleteAttendance', String(options.deleteAttendance));
    }
    return this.http.delete<ApiResponse>(`${this.baseUrl}/${id}`, { params });
  }

  createCourse(courseData: CreateCourseRequest): Observable<ApiResponse<CreateCourseData>> {
    const formData = new FormData();

    formData.append('CourseName', courseData.CourseName);

    if (courseData.coverImage)
      formData.append('coverImage', courseData.coverImage);

    if (courseData.CourseCode)
      formData.append('CourseCode', courseData.CourseCode);

    if (courseData.Description)
      formData.append('Description', courseData.Description);

    if (courseData.MaxStudents != null)
      formData.append('MaxStudents', String(courseData.MaxStudents));

    if (courseData.SpecifiedDomain)
      formData.append('SpecifiedDomain', courseData.SpecifiedDomain);

    if (courseData.CoursePolicy)
      formData.append('CoursePolicy', courseData.CoursePolicy);

    if (courseData.GradingPolicy)
      formData.append('GradingPolicy', courseData.GradingPolicy);

    if (courseData.IdGenType != null)
      formData.append('IdGenType', String(courseData.IdGenType));

    if (courseData.AllowWaitlist != null)
      formData.append('AllowWaitlist', String(courseData.AllowWaitlist));

    if (courseData.AllowDownloads != null)
      formData.append('AllowDownloads', String(courseData.AllowDownloads));

    if (courseData.RestrictToSingleDevice != null)
      formData.append('RestrictToSingleDevice', String(courseData.RestrictToSingleDevice));

    if (courseData.Visibility != null)
      formData.append('Visibility', String(courseData.Visibility));

    if (!courseData.coverImage && courseData.CoverImageUrl)
      formData.append('CoverImageUrl', courseData.CoverImageUrl);

    return this.http.post<ApiResponse<CreateCourseData>>(this.baseUrl, formData);
  }

  getEnrolledCourses(params?: GetEnrolledCoursesParams): Observable<ApiResponse<CourseListItemResponse[]>> {
    let httpParams = new HttpParams();
    if (params?.search) httpParams = httpParams.set('search', params.search);

    return this.http.get<ApiResponse<CourseListItemResponse[]>>(
      `${this.baseUrl}/enrolled`,
      { params: httpParams }
    );
  }

  getPublicCourses(params?: GetPublicCoursesParams): Observable<ApiResponse<PaginatedResponse<CourseListItemResponse>>> {
    let httpParams = new HttpParams();
    if (params?.search) httpParams = httpParams.set('search', params.search);
    if (params?.pageIndex) httpParams = httpParams.set('pageIndex', String(params.pageIndex));
    if (params?.pageSize) httpParams = httpParams.set('pageSize', String(params.pageSize));

    return this.http.get<ApiResponse<PaginatedResponse<CourseListItemResponse>>>(
      `${this.baseUrl}/public`,
      { params: httpParams }
    );
  }

  getArchivedCourses(params?: GetArchivedCoursesParams): Observable<ApiResponse<CourseListItemResponse[]>> {
    let httpParams = new HttpParams();
    if (params?.search) httpParams = httpParams.set('search', params.search);

    return this.http.get<ApiResponse<CourseListItemResponse[]>>(
      `${this.baseUrl}/archived`,
      { params: httpParams }
    );
  }

  joinCourse(body: JoinCourseRequest): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/join`, body);
  }

  createModule(courseId: string, request: CreateModuleRequest): Observable<CreateModuleResponse> {
    return this.http.post<CreateModuleResponse>(`${this.baseUrl}/${courseId}/modules`, request);
  }

  getAllModules(courseId: string): Observable<GetAllModulesResponse> {
    return this.http.get<GetAllModulesResponse>(`${this.baseUrl}/${courseId}/modules`);
  }

  getModuleById(courseId: string, moduleId: string): Observable<GetModuleByIdResponse> {
    return this.http.get<GetModuleByIdResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}`);
  }

  updateModule(courseId: string, moduleId: string, request: UpdateModuleRequest): Observable<UpdateModuleResponse> {
    return this.http.put<UpdateModuleResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}`, request);
  }

  deleteModule(courseId: string, moduleId: string): Observable<DeleteModuleResponse> {
    return this.http.delete<DeleteModuleResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}`);
  }

  reorderModules(courseId: string, request: ReorderModulesRequest): Observable<ReorderModulesResponse> {
    return this.http.put<ReorderModulesResponse>(`${this.baseUrl}/${courseId}/modules/reorder`, request);
  }

  // Enrollment Management APIs
  getCourseEnrollments(courseId: string): Observable<ApiResponse<CourseEnrollmentsResponse>> {
    return this.http.get<ApiResponse<CourseEnrollmentsResponse>>(`${this.baseUrl}/${courseId}/enrollments`);
  }

  getWaitingList(courseId: string): Observable<ApiResponse<WaitingListResponse>> {
    return this.http.get<ApiResponse<WaitingListResponse>>(`${this.baseUrl}/${courseId}/waiting-list`);
  }

  respondToEnrollment(courseId: string, body: RespondToEnrollmentRequest): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/${courseId}/enrollments/respond`, body);
  }

  respondToEnrollmentsBulk(courseId: string, body: RespondToEnrollmentsBulkRequest): Observable<ApiResponse<RespondToEnrollmentsBulkResponse>> {
    return this.http.post<ApiResponse<RespondToEnrollmentsBulkResponse>>(`${this.baseUrl}/${courseId}/enrollments/respond-bulk`, body);
  }

  manageEnrollment(courseId: string, body: ManageEnrollmentRequest): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/${courseId}/enrollments/manage`, body);
  }

  resetStudentDevice(courseId: string, studentUserId: string): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/${courseId}/enrollments/${studentUserId}/reset-device`, {});
  }

  uploadMaterialFile(courseId: string, moduleId: string, request: UploadModuleMaterialRequest): Observable<UploadModuleMaterialResponse> {
    const formData = new FormData();
    formData.append('file', request.file);
    formData.append('isDownloadable', String(Boolean(request.isDownloadable)));
    formData.append('isScreenProtected', String(Boolean(request.isScreenProtected)));
    return this.http.post<UploadModuleMaterialResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}/content`, formData);
  }

  updateMaterialRestrictions(
    courseId: string,
    moduleId: string,
    materialId: string,
    body: UpdateMaterialRestrictionsRequest
  ): Observable<UploadModuleMaterialResponse> {
    return this.http.patch<UploadModuleMaterialResponse>(
      `${this.baseUrl}/${courseId}/modules/${moduleId}/content/${materialId}/restrictions`,
      body
    );
  }

  getModuleMaterial(courseId: string, moduleId: string): Observable<GetModuleMaterialResponse> {
    return this.http.get<GetModuleMaterialResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}/content`);
  }

  downloadModuleMaterial(
    courseId: string,
    moduleId: string,
    materialId: string,
    mode: 'download' | 'view' = 'download'
  ): Observable<Blob> {
    const params = new HttpParams().set('mode', mode);
    return this.http.get(`${this.baseUrl}/${courseId}/modules/${moduleId}/content/${materialId}/download`, {
      params,
      responseType: 'blob'
    });
  }

  deleteModuleMaterial(courseId: string, moduleId: string, materialId: string): Observable<DeleteModuleMaterialResponse> {
    return this.http.delete<DeleteModuleMaterialResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}/content/${materialId}`);
  }

  reorderModuleMaterial(courseId: string, moduleId: string, request: ReorderMaterialRequest): Observable<ReorderMaterialResponse> {
    return this.http.put<ReorderMaterialResponse>(`${this.baseUrl}/${courseId}/modules/${moduleId}/content/reorder`, request);
  }

  getAllModulesWithMaterials(courseId: string): Observable<GetAllModulesWithMaterialsResponse> {
    return this.http.get<GetAllModulesWithMaterialsResponse>(`${this.baseUrl}/${courseId}/modules/with-content`);
  }

}