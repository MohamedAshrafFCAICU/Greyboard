export interface UserProfileResponse {
  statusCode: number;
  success: boolean;
  message: string;
  data: UserProfile;
}

export interface UserProfile {
  userId: string;
  firstName: string;
  lastName: string;
  email: string;
  phoneNumber?: string | null;
  country?: string | null;
  dateOfBirth?: string | null; // YYYY-MM-DD
  title?: string | null;
  pictureUrl?: string | null;
}

export interface UpdateProfileRequest {
  firstName: string;
  lastName: string;
  phoneNumber?: string | null;
  country: string;
  dateOfBirth: string; // YYYY-MM-DD
  title?: string | null;
}

export type UpdateProfileResponse = UserProfileResponse;

export interface ChangeEmailRequest {
  newEmail: string;
}

export interface ChangeEmailResponse {
  statusCode: number;
  success: boolean;
  data: {
    message: string;
  };
}

export interface ConfirmEmailChangeRequest {
  code: string;
}

export interface ConfirmEmailChangeResponse {
  statusCode: number;
  success: boolean;
  message: string;
}

export interface UpdateProfilePictureRequest {
  file: File;
}

export type UpdateProfilePictureResponse = UserProfileResponse;

export type DeleteProfilePictureResponse = UserProfileResponse;

export interface ChangePasswordRequest {
  currentPassword: string;
  newPassword: string;
  confirmNewPassword: string;
}

export interface ChangePasswordResponse {
  statusCode: number;
  success: boolean;
  data: {
    message: string;
  };
}

export interface ApiErrorResponse {
  statusCode: number;
  success: boolean;
  message: string;
  errors?: {
    field: string;
    message: string;
  }[];
}

export interface CompleteProfileRequest {
  username: string;
  password?: string;
  confirmPassword?: string;
  dateOfBirth: string;
  country: string;
}

export interface CompleteProfileResponse {
  statusCode: number;
  success: boolean;
  message: string;
  data: {
    accessToken: string;
    refreshToken: string;
    expiresAt: string;
    userFullName: string;
    email: string;
    role: string;
  };
}
