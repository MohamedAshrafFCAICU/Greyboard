import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../../environments/environment';
import { ApiResponse, CourseInfo, UpdateCourseRequest } from '../models/course.model';

@Injectable({
  providedIn: 'root'
})
export class CourseApiService {
  private baseUrl = `${environment.apiUrl}/Course`;

  constructor(private http: HttpClient) {}

  getCourse(id: string): Observable<ApiResponse<CourseInfo>> {
    return this.http.get<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}`);
  }

  updateCourse(id: string, body: FormData | UpdateCourseRequest): Observable<ApiResponse<CourseInfo>> {
    return this.http.put<ApiResponse<CourseInfo>>(`${this.baseUrl}/${id}`, body);
  }

  leaveCourse(id: string): Observable<ApiResponse> {
    return this.http.post<ApiResponse>(`${this.baseUrl}/${id}/leave`, null);
  }

  deleteCourse(id: string): Observable<ApiResponse> {
    return this.http.delete<ApiResponse>(`${this.baseUrl}/${id}`);
  }
}
