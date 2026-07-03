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

export interface SubmitQuizAnswer {
    QuizQuestionId: string;
    ChosenOptionIndex?: number;
    TextAnswer?: string;
}

export interface SubmitQuizRequest {
    Answers: SubmitQuizAnswer[];
    Video?: File;
}

export interface QuizSubmissionSummary {
    submissionId: string;
    studentFullName: string;
    studentIdInCourse: string;
    submissionDateTime: string;
    gradingStatus: 'Pending' | 'Graded';
}

export interface QuizSubmissionsListData {
    submissions: QuizSubmissionSummary[];
    totalCount: number;
}

export interface SubmissionQuestionOption {
    optionId: string;
    orderIndex: number;
    optionText: string;
    isCorrect: boolean;
}

export interface SubmissionStudentAnswer {
    chosenOptionIndex?: number;
    textAnswer?: string;
    isCorrect: boolean;
}

export interface SubmissionQuestionDetail {
    questionId: string;
    orderIndex: number;
    questionType: string;
    points: number;
    questionText: string;
    attachmentPath?: string;
    correctOptionIndex?: number;
    correctAnswer?: string;
    options?: SubmissionQuestionOption[];
    studentAnswer: SubmissionStudentAnswer;
    score: number;
}

export interface QuizSubmissionDetail {
    submissionId: string;
    studentFullName: string;
    studentIdInCourse: string;
    submissionDateTime: string;
    totalScore: number;
    quizTotalPoints: number;
    gradingStatus: 'Pending' | 'Graded';
    questions: SubmissionQuestionDetail[];
}

export interface CheatingDetectionReport {
    submissionId: string;
    studentFullName: string;
    studentIdInCourse: string;
    riskScore: number;
    suspiciousBehavior: string;
    detectedObjects: string;
    reportJson: string;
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
  lateDurationMinutes: number | null;
  grade: number | null;
  gradingStatus: 'Pending' | 'Graded';
  gradedAt: string | null;
  attachments: SubmissionAttachment[];
  createdOn: string;
}

export interface AssignmentSubmissionListItem {
  submissionId: string;
  studentUserId: string;
  studentName: string;
  studentIdInCourse: string;
  submissionDate: string;
  isCheated: boolean;
  grade: number | null;
  gradingStatus: 'Pending' | 'Graded';
}

export interface InstructorSubmissionDetail {
  submissionId: string;
  studentUserId: string;
  studentName: string;
  studentIdInCourse: string;
  status: string;
  isLate: boolean;
  lateDurationMinutes: number | null;
  grade: number | null;
  gradingStatus: 'Pending' | 'Graded';
  gradedAt: string | null;
  submissionDate: string;
  attachments: SubmissionAttachment[];
  isCheated: boolean;
}

export interface PlagiarismReport {
  id: string;
  assignmentSubmissionId: string;
  confidence: number;
  category: string;
  riskScore: number;
  reportJson: string;
  isCheated: boolean;
}

export type GetAllAssignmentsResponse = ApiResponse<AssignmentListItem[]>;
export type GetAssignmentByIdResponse = ApiResponse<AssignmentDetail>;
export type CreateOrUpdateAssignmentResponse = ApiResponse<AssignmentDetail>;
export type DeleteAssignmentResponse = ApiResponse<null>;
export type SubmitAssignmentResponse = ApiResponse<SubmissionData>;
export type DeleteSubmissionResponse = ApiResponse<null>;
export type GetAssignmentSubmissionsResponse = ApiResponse<AssignmentSubmissionListItem[]>;
export type GetInstructorSubmissionDetailResponse = ApiResponse<InstructorSubmissionDetail>;
export type GetPlagiarismReportResponse = ApiResponse<PlagiarismReport>;
export type GetMySubmissionResponse = ApiResponse<SubmissionData>;
export type UpdatePlagiarismStatusResponse = ApiResponse<null>;

export type GetQuizSubmissionsResponse = ApiResponse<QuizSubmissionsListData>;

export type GetQuizSubmissionDetailResponse = ApiResponse<QuizSubmissionDetail>;

export type SubmitQuizResponse = ApiResponse<string>;

export type GetCheatingReportResponse = ApiResponse<CheatingDetectionReport>;
