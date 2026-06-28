import { TestBed } from '@angular/core/testing';
import { HttpInterceptorFn, HttpErrorResponse } from '@angular/common/http';
import { provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { HttpClient } from '@angular/common/http';
import { provideRouter } from '@angular/router';

import { errorInterceptor } from './error-interceptor';

describe('errorInterceptor', () => {
  let httpMock: HttpTestingController;
  let http: HttpClient;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter([]),
        provideHttpClient(withInterceptors([errorInterceptor])),
        provideHttpClientTesting()
      ]
    });

    httpMock = TestBed.inject(HttpTestingController);
    http = TestBed.inject(HttpClient);
  });

  afterEach(() => httpMock.verify());

  it('should pass through successful responses', (done) => {
    http.get('/api/test').subscribe({
      next: (res) => {
        expect(res).toBeTruthy();
        done();
      }
    });

    httpMock.expectOne('/api/test').flush({ ok: true });
  });

  it('should re-throw 403 errors so components can handle them', (done) => {
    http.get('/api/test').subscribe({
      error: (err: HttpErrorResponse) => {
        expect(err.status).toBe(403);
        done();
      }
    });

    httpMock.expectOne('/api/test').flush(
      { message: 'Forbidden' },
      { status: 403, statusText: 'Forbidden' }
    );
  });

  it('should re-throw 404 errors so components can handle them', (done) => {
    http.get('/api/test').subscribe({
      error: (err: HttpErrorResponse) => {
        expect(err.status).toBe(404);
        done();
      }
    });

    httpMock.expectOne('/api/test').flush(
      { message: 'Not Found' },
      { status: 404, statusText: 'Not Found' }
    );
  });

  it('should re-throw 500 errors so components can handle them', (done) => {
    http.get('/api/test').subscribe({
      error: (err: HttpErrorResponse) => {
        expect(err.status).toBe(500);
        done();
      }
    });

    httpMock.expectOne('/api/test').flush(
      { message: 'Server Error' },
      { status: 500, statusText: 'Internal Server Error' }
    );
  });
});
