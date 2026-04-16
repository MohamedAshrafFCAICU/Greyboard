import { Component } from '@angular/core';
import { DatePipe, NgClass } from '@angular/common';
import { RouterOutlet } from '@angular/router';
import { catchError, of } from 'rxjs';
import { BackendHealthService, HealthResponse } from './backend-health.service';

@Component({
  selector: 'app-root',
  standalone: true,
  imports: [RouterOutlet, NgClass, DatePipe],
  templateUrl: './app.component.html',
  styleUrl: './app.component.css'
})
export class AppComponent {
  protected readonly title = 'Greyboard';
  protected healthResponse: HealthResponse | null = null;
  protected errorMessage: string | null = null;
  protected isLoading = false;

  constructor(private readonly backendHealthService: BackendHealthService) {
    this.testBackendConnection();
  }

  protected testBackendConnection(): void {
    this.isLoading = true;
    this.errorMessage = null;

    this.backendHealthService
      .checkHealth()
      .pipe(
        catchError((error) => {
          this.healthResponse = null;
          this.errorMessage = error?.message ?? 'Failed to reach the backend API.';
          this.isLoading = false;
          return of(null);
        })
      )
      .subscribe((response) => {
        if (response) {
          this.healthResponse = response;
        }

        this.isLoading = false;
      });
  }
}
