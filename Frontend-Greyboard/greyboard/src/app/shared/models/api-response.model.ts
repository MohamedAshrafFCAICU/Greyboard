export interface ApiResponse<T = null> {
  statusCode: number;
  success: boolean;
  isSuccess?: boolean;
  message: string;
  timestamp?: string;
  data?: T;
  errors?: { field: string; message: string }[];
}

export interface PaginatedResponse<T> {
  items: T[];
  pageIndex: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
}
