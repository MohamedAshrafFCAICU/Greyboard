import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '@env';

export interface HealthResponse {
  status: string;
  service: string;
  environment: string;
  timestamp: string;
}

@Injectable({
  providedIn: 'root'
})
export class BackendHealthService {
  
  private readonly http = inject(HttpClient);
  private readonly apiUrl = `${environment.mediaUrl}/health`;

  checkHealth(): Observable<HealthResponse> {
    return this.http.get<HealthResponse>(this.apiUrl);
  }
}
