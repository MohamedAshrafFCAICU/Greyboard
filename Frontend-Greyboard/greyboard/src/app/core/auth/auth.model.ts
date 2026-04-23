export interface registerRequest {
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

export interface registerResponse
{
    statusCode: number,
    success: boolean,
    message: string,
    timestamp: string,
    traceId: string,
    data: {
        userId: string,
        email: string,
        username: string,
        fullName: string,
        message: string
    }
}

export interface confirmEmailRequest {
    code: string;
}

export interface confirmEmailResponse {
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

export interface loginRequest { 
    username: string;
    password: string;
}

export interface loginResponse { 
    statusCode: number,
    success: boolean,
    message: string,
    data: AuthTokenData,
    timestamp: string
}

export interface refreshTokenRequest { 
    refreshToken: string
}

export interface refreshTokenResponse { 
    statusCode: number,
    success: boolean,
    message: string,
    data: AuthTokenData
}

export enum ExternalProvider {
    Microsoft = 1,
    Google = 2
}

export interface externalLoginRequest {
    provider: ExternalProvider;
    token: string;
}

export interface externalLoginResponse {
    statusCode: number;
    message: string;
    data: AuthTokenData & { isNewUser: boolean };
}

export interface logoutRequest {
    refreshToken: string;
}

export interface logoutResponse { 
    status: number;
    message: string;
    data: boolean;
}

export interface forgotPasswordRequest {
    email: string;
}

export interface forgotPasswordResponse {
    statusCode: number;
    sucess: boolean;
    data: {
        message: string;
    };
}

export interface resetPasswordRequest { 
    code: string;
    newPassword: string;
    confirmNewPassword: string;
}

export interface resetPasswordResponse { 
    statusCode: number;
    data: {
        message: string;
    };
}