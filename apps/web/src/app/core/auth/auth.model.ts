export interface RegisterRequest {
    firstName: string;
    lastName: string;
    username: string;
    email: string;
    password: string;
    confirmPassword: string;
    title?: string;
    phoneNumber?: string;
    dateOfBirth: string;
    country: string;
}

export interface RegisterResponse {
    statusCode: number;
    success: boolean;
    message: string;
    timestamp?: string;
    traceId?: string;
    data: {
        userId: string;
        email: string;
        username: string;
        fullName: string;
        message: string;
    };
}

export interface ConfirmEmailRequest {
    code: string;
}

export interface ConfirmEmailResponse {
    success: boolean;
    data: {
        userId?: string;
        email?: string;
        isConfirmed?: boolean;
        message: string;
    };
}

export interface AuthTokenData {
    accessToken: string;
    refreshToken: string;
    expiresAt: string;
    userFullName: string;
    email: string;
    role: string;
}

export interface LoginRequest { 
    username: string;
    password: string;
}

export interface LoginResponse { 
    statusCode: number;
    success: boolean;
    message: string;
    data: AuthTokenData;
    timestamp?: string;
}

export interface RefreshTokenRequest { 
    refreshToken: string;
}

export interface RefreshTokenResponse { 
    statusCode: number;
    success: boolean;
    message: string;
    data: AuthTokenData;
}

export enum ExternalProvider {
    Microsoft = 1,
    Google = 2
}

export interface ExternalLoginRequest {
    provider: ExternalProvider;
    token: string;
}

export interface ExternalLoginResponse {
    statusCode: number;
    success: boolean;
    message: string;
    data: AuthTokenData & { isNewUser: boolean };
}

export interface LogoutRequest {
    refreshToken: string;
}

export interface LogoutResponse { 
    statusCode: number;
    success: boolean;
    message: string;
    data?: boolean;
}

export interface ForgotPasswordRequest {
    email: string;
}

export interface ForgotPasswordResponse {
    statusCode: number;
    success: boolean;
    data: {
        message: string;
    };
}

export interface ResetPasswordRequest { 
    code: string;
    newPassword: string;
    confirmNewPassword: string;
}

export interface ResetPasswordResponse { 
    statusCode: number;
    success: boolean;
    data: {
        message: string;
    };
}