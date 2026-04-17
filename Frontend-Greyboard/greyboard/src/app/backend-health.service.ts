import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';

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
  private readonly apiUrl = 'http://localhost:5112/health';

  checkHealth(): Observable<HealthResponse> {
    return this.http.get<HealthResponse>(this.apiUrl);
  }
}
