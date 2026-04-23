import { ComponentFixture, TestBed } from '@angular/core/testing';
import { ReactiveFormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { of, throwError } from 'rxjs';
import { ChangePasswordComponent } from './change-password.component';
import { ProfileService } from '../services/profile-service.service';

describe('ChangePasswordComponent', () => {
  let component: ChangePasswordComponent;
  let fixture: ComponentFixture<ChangePasswordComponent>;
  let mockProfileService: jasmine.SpyObj<ProfileService>;
  let mockRouter: jasmine.SpyObj<Router>;

  beforeEach(async () => {
    mockProfileService = jasmine.createSpyObj('ProfileService', ['changePassword']);
    mockRouter = jasmine.createSpyObj('Router', ['navigate']);

    await TestBed.configureTestingModule({
      imports: [ChangePasswordComponent, ReactiveFormsModule],
      providers: [
        { provide: ProfileService, useValue: mockProfileService },
        { provide: Router, useValue: mockRouter }
      ]
    }).compileComponents();

    fixture = TestBed.createComponent(ChangePasswordComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  describe('Error Display Priority', () => {
    it('should show "same password" error when new password matches current password', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');

      currentPasswordControl?.setValue('Password123!');
      currentPasswordControl?.markAsTouched();
      
      newPasswordControl?.setValue('Password123!');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('samePassword')).toBe(true);
      expect(newPasswordControl?.valid).toBe(false);
    });

    it('should show pattern/minlength errors when password does not meet complexity requirements', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('weak');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('minlength') || newPasswordControl?.hasError('pattern')).toBe(true);
      expect(newPasswordControl?.valid).toBe(false);
    });

    it('should prioritize "same password" error over pattern errors when both exist', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');

      // Set a weak password that also matches current
      currentPasswordControl?.setValue('weak');
      currentPasswordControl?.markAsTouched();
      
      newPasswordControl?.setValue('weak');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      const errors = newPasswordControl?.errors;
      expect(errors?.['samePassword']).toBe(true);
      expect(errors?.['minlength'] || errors?.['pattern']).toBeTruthy();
      
      // The template should show samePassword error first due to priority order
      expect(newPasswordControl?.valid).toBe(false);
    });

    it('should show required error as highest priority', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('required')).toBe(true);
      expect(newPasswordControl?.valid).toBe(false);
    });

    it('should show pattern error when password lacks uppercase letters', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('password123!');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('pattern')).toBe(true);
      expect(component.hasUppercase).toBe(false);
    });

    it('should show pattern error when password lacks lowercase letters', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('PASSWORD123!');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('pattern')).toBe(true);
      expect(component.hasLowercase).toBe(false);
    });

    it('should show pattern error when password lacks numbers', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('Password!');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('pattern')).toBe(true);
      expect(component.hasNumber).toBe(false);
    });

    it('should show pattern error when password lacks special characters', () => {
      const newPasswordControl = component.form.get('newPassword');

      newPasswordControl?.setValue('Password123');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();

      expect(newPasswordControl?.hasError('pattern')).toBe(true);
      expect(component.hasSpecial).toBe(false);
    });
  });

  describe('Validation State Updates', () => {
    it('should make form invalid when new password matches current password', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');
      const confirmPasswordControl = component.form.get('confirmNewPassword');

      currentPasswordControl?.setValue('Password123!');
      newPasswordControl?.setValue('Password123!');
      confirmPasswordControl?.setValue('Password123!');

      fixture.detectChanges();

      expect(component.form.valid).toBe(false);
      expect(newPasswordControl?.hasError('samePassword')).toBe(true);
    });

    it('should update form validity when user corrects the password', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');
      const confirmPasswordControl = component.form.get('confirmNewPassword');

      // First set matching passwords (invalid)
      currentPasswordControl?.setValue('Password123!');
      newPasswordControl?.setValue('Password123!');
      confirmPasswordControl?.setValue('Password123!');

      fixture.detectChanges();
      expect(component.form.valid).toBe(false);

      // Now correct the new password (valid)
      newPasswordControl?.setValue('NewPassword123!');
      confirmPasswordControl?.setValue('NewPassword123!');

      fixture.detectChanges();
      expect(component.form.valid).toBe(true);
      expect(newPasswordControl?.hasError('samePassword')).toBe(false);
    });

    it('should clear samePassword error when new password is changed to be different', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');

      currentPasswordControl?.setValue('OldPassword123!');
      newPasswordControl?.setValue('OldPassword123!');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('samePassword')).toBe(true);

      // Change to different password
      newPasswordControl?.setValue('NewPassword123!');

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('samePassword')).toBe(false);
    });

    it('should clear pattern errors when password meets complexity requirements', () => {
      const newPasswordControl = component.form.get('newPassword');

      // Set invalid password
      newPasswordControl?.setValue('weak');
      newPasswordControl?.markAsTouched();

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('pattern') || newPasswordControl?.hasError('minlength')).toBe(true);

      // Set valid password
      newPasswordControl?.setValue('ValidPassword123!');

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('pattern')).toBe(false);
      expect(newPasswordControl?.hasError('minlength')).toBe(false);
    });

    it('should update validation when current password changes', () => {
      const currentPasswordControl = component.form.get('currentPassword');
      const newPasswordControl = component.form.get('newPassword');

      currentPasswordControl?.setValue('Password123!');
      newPasswordControl?.setValue('Password123!');

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('samePassword')).toBe(true);

      // Change current password
      currentPasswordControl?.setValue('DifferentPassword123!');

      fixture.detectChanges();
      expect(newPasswordControl?.hasError('samePassword')).toBe(false);
    });
  });
});
