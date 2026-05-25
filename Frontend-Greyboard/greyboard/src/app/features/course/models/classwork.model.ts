import { ApiResponse } from "./course.model";

export interface CreateOrUpdateQuizRequest {
    QuizId?: string;                              
    Title: string;
    Description: string;
    StartDateTime: string;                        
    DurationMinutes: number;
    TotalPoints: number;
    QuizType: QuizType;
    RandomizeQuestions: boolean;
    ShowCorrectAnswers: boolean;
    EnableAutoGradingForWrittenQuestions: boolean;
    EnableCheatDetection: boolean;
    Questions: QuizQuestion[];
    Attachments?: Map<number, File>;
}

export interface QuizQuestion {
    OrderIndex: number;
    QuestionType: QuestionType;
    Points: number;
    QuestionText: string;
    CorrectOptionIndex?: number;                  
    CorrectAnswer?: string;                       
    Options?: QuizQuestionOption[];               
}

export interface QuizQuestionOption {
    OrderIndex: number;
    OptionText: string;
    IsCorrect: boolean;
}

export enum QuizType {
    MCQ = 0,
    Written = 1,
    Mixed = 2,
}

export enum QuestionType {
    MCQ = 0,
    Written = 1,
}

export interface QuizData{
    id: string
    title: string,
    description: string,
    startDateTime: string,
    durationMinutes: number,
    totalPoints: number,
    numberOfQuestions: number,
    quizType: string,
    enableAutoGradingForWrittenQuestions: boolean,
    enableCheatDetection: boolean,
    status: string,
    displayStatus: string,
    submissionStatus: string,
    createdOn: string
}

export interface QuizQuestionOptionDetail {
    id: string;
    orderIndex: number;
    optionText: string;
    isCorrect: boolean;
}

export interface QuizQuestionDetail {
    id: string;
    orderIndex: number;
    questionType: QuestionType;
    points: number;
    questionText: string;
    correctOptionIndex?: number;
    correctAnswer?: string;
    attachmentPath?: string;
    options?: QuizQuestionOptionDetail[];
}

export interface QuizDetailData extends QuizData {
    questions: QuizQuestionDetail[];
    randomizeQuestions: boolean;
    showCorrectAnswers: boolean;
}

export type CreateUpdateOrDeleteQuizResponse = ApiResponse<string>;

export type GetAllQuizzesResponse = ApiResponse<QuizData[]>;

export type GetQuizByIdResponse = ApiResponse<QuizDetailData>;

// ── Assignment models ────────────────────────────────────────────────────

export interface AssignmentAttachment {
  id: string;
  fileName: string;
  fileExtension: string;
  fileSize: number;
  createdOn: string;
}

export interface AssignmentListItem {
  id: string;
  title: string;
  maxPoints: number;
  dueDate: string;
  status: string;
  allowLateSubmission: boolean;
  checkPlagiarism: boolean;
  isAutoGraded: boolean;
  attachmentCount: number;
  submissionCount: number;
  createdOn: string;
}

export interface AssignmentDetail extends AssignmentListItem {
  instructions: string | null;
  latePenaltyPercentagePerDay: number | null;
  latePenaltyDurationDays: number | null;
  plagiarismRiskThreshold: number | null;
  attachments: AssignmentAttachment[];
}

export interface SubmissionAttachment {
  id: string;
  fileName: string;
  fileExtension: string;
  fileSize: number;
  createdOn: string;
}

export interface SubmissionData {
  id: string;
  assignmentId: string;
  studentUserId: string;
  status: string;
  isLate: boolean;
  lateDuration: string | null;
  grade: number | null;
  gradedAt: string | null;
  attachments: SubmissionAttachment[];
  createdOn: string;
}

export type GetAllAssignmentsResponse = ApiResponse<AssignmentListItem[]>;
export type GetAssignmentByIdResponse = ApiResponse<AssignmentDetail>;
export type CreateOrUpdateAssignmentResponse = ApiResponse<AssignmentDetail>;
export type DeleteAssignmentResponse = ApiResponse<null>;
export type SubmitAssignmentResponse = ApiResponse<SubmissionData>;
export type DeleteSubmissionResponse = ApiResponse<null>;