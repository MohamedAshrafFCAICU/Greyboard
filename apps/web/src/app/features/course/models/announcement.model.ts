import { ApiResponse } from './course.model';

// Announcement List Response
export interface AnnouncementData {
  id: string;
  courseId: string;
  title: string;
  content: string;
  createdByUserId: string;
  createdByName: string;
  createdOn: string;
  isPinned: boolean;
  isEdited: boolean;
  allowComments: boolean;
  attachmentCount: number;
  commentCount: number;
}

// Announcement Detail Response
export interface AnnouncementDetailData {
  id: string;
  courseId: string;
  title: string;
  content: string;
  createdByUserId: string;
  createdByName: string;
  createdOn: string;
  isPinned: boolean;
  isEdited: boolean;
  allowComments: boolean;
  attachments: AttachmentData[];
  commentCount: number;
}

// Attachment Data
export interface AttachmentData {
  id: string;
  announcementId: string;
  fileName: string;
  fileExtension: string;
  fileSize: number;
  uploadedOn: string;
}

// Comment Data (with nested replies)
export interface CommentData {
  id: string;
  announcementId: string;
  content: string;
  userId: string;
  createdByName: string;
  createdOn: string;
  isPinned: boolean;
  isEdited: boolean;
  parentCommentId: string | null;
  replies: CommentData[];
}

// Request Models
export interface CreateAnnouncementRequest {
  Title: string;              // max 256 chars
  Content: string;            // max 10000 chars
  IsPinned: boolean;
  AllowComments: boolean;
  Attachments: File[];        // multi-file upload
}

export interface UpdateAnnouncementRequest {
  Title: string;
  Content: string;
  IsPinned: boolean;
  AllowComments: boolean;
  RemoveAttachmentIds: string[];
  NewAttachments: File[];
}

export interface AddCommentRequest {
  Content: string;
  ParentCommentId: string | null;
}

export interface UpdateCommentRequest {
  Content: string;
}

// Response Type Aliases

export type GetAnnouncementsResponse = ApiResponse<AnnouncementData[]>;

export type GetAnnouncementByIdResponse = ApiResponse<AnnouncementDetailData>;

export type CreateAnnouncementResponse = ApiResponse<AnnouncementData>;

export type UpdateAnnouncementResponse = ApiResponse<AnnouncementData>;

export type DeleteAnnouncementResponse = ApiResponse<null>;

export type GetCommentsResponse = ApiResponse<CommentData[]>;

export type AddCommentResponse = ApiResponse<CommentData>;

export type UpdateCommentResponse = ApiResponse<CommentData>;

export type DeleteCommentResponse = ApiResponse<null>;

export type PinCommentResponse = ApiResponse<null>;

export type UnpinCommentResponse = ApiResponse<null>;
