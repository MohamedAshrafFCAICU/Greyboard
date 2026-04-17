import { inject, Injectable } from '@angular/core';
import { BehaviorSubject, Observable } from 'rxjs';
import { Router } from '@angular/router';
import { AuthApi } from './auth-api';
import {  confirmEmailResponse, registerRequest, registerResponse } from './auth.model';

@Injectable({
  providedIn: 'root',
})
export class AuthService {
  

  // CurrentUserSubject is a BehaviorSubject that holds the current user's loginResponse or null if not logged in
  // private currentUserSubject: BehaviorSubject<loginResponse | null> = new BehaviorSubject<loginResponse | null>(null);
  
  // currentUser is an Observable that components can subscribe to in order to get updates on the current user
  // public currentUser: Observable<loginResponse | null> = this.currentUserSubject.asObservable();

  // isAuthenticatedSubject is a BehaviorSubject that holds a boolean indicating whether the user is authenticated or not
  private isAuthenticatedSubject = new BehaviorSubject<boolean>(false);
  
  // isAuthenticated is an Observable that components can subscribe to in order to get updates on the authentication status
  public isAuthenticated = this.isAuthenticatedSubject.asObservable();

  // Inject AuthApi for making API calls and Router for navigation
  private readonly authApi = inject(AuthApi);
  private readonly router = inject(Router);

  // register is a public method that takes a registerRequest and calls the AuthApi to create a new account
  public register(request: registerRequest): Observable<registerResponse> {
    return this.authApi.register(request);
  }

  // confirmEmail is a public method that takes a confirmation code and calls the AuthApi to confirm the user's email
  public confirmEmail(code: string): Observable<confirmEmailResponse> {
    return this.authApi.confirmEmail({ code });
  }

}
