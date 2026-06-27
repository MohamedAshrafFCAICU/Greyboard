import { ApiResponse } from './course.model';

export enum EventType {
    Lecture = 0,
    Lab = 1,
    Exam = 2,
    Meeting = 3,
    Assignment = 4,
    Quiz = 5,
    Other = 6,
}

export interface CourseCalendarEventData {
    id: string;
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    eventType: string;              
    source: string;                 
    linkedEntityId: string | null;
    color: string;                  
    isRecurring: boolean;
    recurrenceGroupId: string | null;
    createdByUserName: string;
    createdOn: string;              
}

export interface CreateCourseCalendarEventRequest {
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    eventType: EventType;
    isRecurring: boolean;
    recurrenceEndDate: string | null; 
}

export interface UpdateCourseCalendarEventRequest {
    title: string;
    description: string;
    startDateTime: string;          
    endDateTime: string;            
    eventType: EventType;
    updateAllInGroup: boolean;      
}

export interface GetCourseCalendarEventsParams {
    year?: number;
    month?: number;                 
}

export type GetCourseCalendarEventsResponse = ApiResponse<CourseCalendarEventData[]>;
export type GetCourseCalendarEventByIdResponse = ApiResponse<CourseCalendarEventData>;
export type CreateCourseCalendarEventResponse = ApiResponse<CourseCalendarEventData[]>; 
export type UpdateCourseCalendarEventResponse = ApiResponse<CourseCalendarEventData>;
export type DeleteCourseCalendarEventResponse = ApiResponse<null>;