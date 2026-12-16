import { ApiResponse } from '../../../shared/models/api-response.model';

export interface LiveSessionItem {
  id: string;
  courseId: string;
  title: string;
  description?: string | null;
  roomName: string;
  status: 'Scheduled' | 'Live' | 'Ended' | string;
  scheduledAt?: string | null;
  startedAt?: string | null;
  endedAt?: string | null;
  isStrictProtected: boolean;
  enableWatermark: boolean;
  allowStudentRecording: boolean;
  violationCount: number;
  createdOn: string;
}

export interface CreateLiveSessionRequest {
  title: string;
  description?: string;
  scheduledAt?: string | null;
  startImmediately: boolean;
  isStrictProtected: boolean;
  enableWatermark: boolean;
}

export interface JoinLiveSessionResponse {
  sessionId: string;
  title: string;
  jitsiDomain: string;
  roomName: string;
  jwt?: string | null;
  isModerator: boolean;
  displayName: string;
  email: string;
  studentIdInCourse?: string | null;
  isStrictProtected: boolean;
  enableWatermark: boolean;
  allowStudentRecording: boolean;
  watermarkText: string;
}

export interface LiveSessionViolationItem {
  id: string;
  liveSessionId: string;
  userId: string;
  userFullName: string;
  studentIdInCourse?: string | null;
  violationType: string;
  details: string;
  clientPlatform: string;
  occurredAt: string;
}

export interface ReportLiveSessionViolationRequest {
  violationType:
    | 'ScreenRecorderDetected'
    | 'WatermarkTampered'
    | 'VirtualCameraDetected'
    | 'ScreenCaptureAttempt'
    | 'DevToolsOpened'
    | 'UnauthorizedClient';
  details: string;
  clientPlatform: string;
}

export interface GreyboardDesktopBridge {
  isProtectedDesktop: boolean;
  platform: 'ElectronDesktop';
  version?: string;
  deviceId?: string;
  deviceName?: string;
  onRecorderDetected: (callback: (payload: { processName: string; detectedAt: string }) => void) => () => void;
  setMeetingActive?: (active: boolean) => void;
  setProtectionActive?: (active: boolean) => void;
  openExternalUrl?: (url: string) => Promise<boolean>;
  checkRecorders?: () => Promise<{ processName: string | null }>;
}

declare global {
  interface Window {
    JitsiMeetExternalAPI?: any;
    greyboardDesktop?: GreyboardDesktopBridge;
  }
}

export type LiveSessionListApiResponse = ApiResponse<LiveSessionItem[]>;
export type LiveSessionApiResponse = ApiResponse<LiveSessionItem>;
export type JoinLiveSessionApiResponse = ApiResponse<JoinLiveSessionResponse>;
export type LiveSessionViolationsApiResponse = ApiResponse<LiveSessionViolationItem[]>;
