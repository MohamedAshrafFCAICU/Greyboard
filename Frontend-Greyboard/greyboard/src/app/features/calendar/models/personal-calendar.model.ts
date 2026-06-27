export interface ApiResponse<T = null> {
    statusCode: number;
    success: boolean;
    isSuccess?: boolean;
    message: string;
    timestamp?: string;
    data?: T;
    errors?: { field: string; message: string }[];
}

export enum EventType {
    Lecture = 0,
    Lab = 1,
    Exam = 2,
    Meeting = 3,
    Assignment = 4,
    Quiz = 5,
    Other = 6,
}

export interface AggregatedCalendarEventData {
    id: string;
    title: string;
    description: string | null;
    startDateTime: string;          
    endDateTime: string;            
    color: string;
    eventSource: 'personal' | 'course';
    courseId: string | null;        
    courseName: string | null;      
    eventType: string | null;       
    isRecurring: boolean;
    recurrenceGroupId: string | null;
}

export interface UserCalendarEventData {
    id: string;
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    color: string;                  
    isRecurring: boolean;
    recurrenceGroupId: string | null;
}

export interface CreatePersonalCalendarEventRequest {
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    color?: string;                 
    isRecurring: boolean;
    recurrenceEndDate: string | null; 
}

export interface UpdatePersonalCalendarEventRequest {
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    color?: string;
    updateAllInGroup: boolean;     
}

export interface GetPersonalCalendarEventsParams {
    year?: number;
    month?: number;                 
}

export type GetAggregatedCalendarResponse = ApiResponse<AggregatedCalendarEventData[]>;
export type CreatePersonalCalendarEventResponse = ApiResponse<UserCalendarEventData[]>; 
export type UpdatePersonalCalendarEventResponse = ApiResponse<UserCalendarEventData>;
export type DeletePersonalCalendarEventResponse = ApiResponse<null>;