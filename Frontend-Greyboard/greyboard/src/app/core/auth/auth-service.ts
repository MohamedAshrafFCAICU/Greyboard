import { inject, Injectable } from '@angular/core';
import { BehaviorSubject, Observable, tap } from 'rxjs';
import { Router } from '@angular/router';
import { AuthApi } from './auth-api';
import { confirmEmailRequest, confirmEmailResponse, loginRequest, loginResponse, registerRequest, registerResponse } from './auth.model';

@Injectable({
  providedIn: 'root',
})
export class AuthService {
  

  // CurrentUserSubject is a BehaviorSubject that holds the current user's loginResponse or null if not logged in
  private currentUserSubject: BehaviorSubject<loginResponse | null> = new BehaviorSubject<loginResponse | null>(null);
  
  // currentUser is an Observable that components can subscribe to in order to get updates on the current user
  public currentUser: Observable<loginResponse | null> = this.currentUserSubject.asObservable();

  // isAuthenticatedSubject is a BehaviorSubject that holds a boolean indicating whether the user is authenticated or not
  private isAuthenticatedSubject = new BehaviorSubject<boolean>(false);
  
  // isAuthenticated is an Observable that components can subscribe to in order to get updates on the authentication status
  public isAuthenticated = this.isAuthenticatedSubject.asObservable();

  // Inject AuthApi for making API calls and Router for navigation
  private readonly authApi = inject(AuthApi);
  private readonly router = inject(Router);

  // handleSuccessfullLogin is a private method that processes the login response, stores the token, and updates the authentication state
  private handleSuccessfullLogin(loginResponse: loginResponse): boolean{

    const token = loginResponse.accessToken;
    if (token) {
      // Store the access token and refresh token in local storage for persistence
      localStorage.setItem('authToken', token);
      localStorage.setItem('refreshToken', loginResponse.refreshToken);
      // Update the currentUserSubject with the new loginResponse
      this.currentUserSubject.next(loginResponse);
      this.isAuthenticatedSubject.next(true);
      return true;
    }
    else { 
      console.error('Auth response is missing accessToken:', loginResponse);
      this.isAuthenticatedSubject.next(false);
      return false;
    }

  }

  // login is a public method that takes a loginRequest, calls the AuthApi to perform the login, and processes the response
  public login(loginRequest: loginRequest): Observable<loginResponse> {
    return this.authApi.login(loginRequest).pipe(
      tap({
        next: (response) => {
          if (this.handleSuccessfullLogin(response)) {
            this.router.navigate(['/profile']);
          }
        },
        error: (err) => {
          console.error('Login failed:', err);
        }
      }
      )
    );
  }


  // clearAuthData is a private method that clears the authentication data from local storage and resets the authentication state
  private clearAuthData(): void {
    // Clear local storage
    localStorage.removeItem('authToken');
    localStorage.removeItem('refreshToken');
    // Reset the currentUserSubject to null and isAuthenticatedSubject to false
    this.currentUserSubject.next(null);
    this.isAuthenticatedSubject.next(false);
  }

  // register is a public method that takes a registerRequest and calls the AuthApi to create a new account
  public register(request: registerRequest): Observable<registerResponse> {
    return this.authApi.register(request);
  }

  // confirmEmail is a public method that takes a confirmation code and calls the AuthApi to confirm the user's email
  public confirmEmail(code: confirmEmailRequest): Observable<confirmEmailResponse> {
    return this.authApi.confirmEmail(code);
  }

  // logout is a public method that calls the AuthApi to perform the logout and processes the response to clear authentication data and navigate to the login page
  public logout(): void {

    this.authApi.logout().subscribe({
      next: (response) => {
        if (response.success) {
          this.clearAuthData();
          this.router.navigate(['/login']);
        }
      },
      error: (err) => {
        console.error('Logout failed:', err);
      }
    });
  }

}
