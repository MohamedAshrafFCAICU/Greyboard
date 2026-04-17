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