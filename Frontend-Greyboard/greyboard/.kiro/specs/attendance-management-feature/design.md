# Design Document

## Overview

The Attendance Management feature enables instructors to create attendance topics, generate QR codes for students to scan, manually add students to attendance records, and manage attendance data. Students can scan QR codes using their device camera to record their attendance. The feature is implemented as part of the course tabs in the Angular frontend application, integrating with the backend Attendance Management API. The implementation uses angularx-qrcode for QR code generation and @zxing/ngx-scanner for camera-based QR code scanning.

## Architecture

The attendance feature follows the existing Angular application architecture with the following layers:

### Component Layer
- **AttendanceComponent**: Main component managing the attendance tab view, handling role-based rendering (instructor vs student view)
- **GenerateQRDialogComponent**: Modal dialog for instructors to generate new QR codes
- **QRCodeDisplayComponent**: Component to display generated QR codes with expiration information
- **QRCodeScannerComponent**: Modal component for students to scan QR codes using device camera
- **AddStudentDialogComponent**: Modal dialog for instructors to manually add students to attendance topics
- **AttendanceTopicItemComponent**: Reusable component to display individual attendance topics with expand/collapse functionality

### Service Layer
- **AttendanceApiService**: Handles all HTTP communication with backend Attendance API endpoints
- **AttendanceStateService**: Manages attendance state using RxJS BehaviorSubjects, provides observables for components

### Model Layer
- **attendance.model.ts**: TypeScript interfaces and types for all attendance-related data structures

### Integration Points
- **CourseStateService**: Provides current course ID and user role
- **AuthService**: Provides authentication token for API requests
- **HTTP Interceptor**: Automatically adds Bearer token to all requests

## Components and Interfaces

### AttendanceComponent

**Purpose**: Main container component for the attendance tab

**Key Properties**:
```typescript
courseId: string;
userRole: UserRole;
attendanceTopics: AttendanceTopic[];
loading: boolean;
error: string | null;
expandedTopicIds: Set<string>;
```

**Key Methods**:
```typescript
ngOnInit(): void // Initialize component, load attendance data
loadAttendanceTopics(): void // Fetch all attendance topics
openGenerateQRDialog(): void // Open QR generation dialog
openAddStudentDialog(topicId: string): void // Open add student dialog
toggleTopicExpansion(topicId: string): void // Expand/collapse topic
confirmDeleteTopic(topicId: string): void // Delete attendance topic
confirmRemoveScan(topicId: string, scanId: string): void // Remove student scan
publishGrades(topicId: string): void // Publish grades for topic
```

**Template Structure**:
- Header with "Generate QR Code" button (instructor only)
- Loading spinner during data fetch
- Error message display
- List of attendance topics with:
  - Collapse/expand chevron
  - Topic name, attended count, points
  - Publish Grades button (instructor)
  - Student list (when expanded)
  - Add Student button (instructor, when expanded)
- Empty state message when no topics exist
- "Scan QR Code" button (student only)

### GenerateQRDialogComponent

**Purpose**: Modal dialog for generating QR codes

**Key Properties**:
```typescript
courseId: string;
existingTopics: string[]; // List of existing topic names
form: FormGroup;
loading: boolean;
error: string | null;
```

**Form Fields**:
```typescript
topicName: FormControl<string> // Required, or select from existing
durationInMinutes: FormControl<number> // Required, positive integer
expectedNumberOfStudents: FormControl<number> // Required, positive integer
points: FormControl<number | null> // Required only for new topics, positive decimal
```

**Key Methods**:
```typescript
onSubmit(): void // Validate and submit QR generation request
isNewTopic(): boolean // Check if topic name is new
onClose(): void // Close dialog
```

**Validation Rules**:
- Topic name: required, max 100 characters
- Duration: required, min 1, max 1440 (24 hours)
- Expected students: required, min 1
- Points: required if new topic, min 0.01, max 100

### QRCodeDisplayComponent

**Purpose**: Display generated QR code with metadata

**Key Properties**:
```typescript
qrCodeData: QRCodeGenerationResponse;
expirationCountdown: string;
intervalId: number | null;
```

**Key Methods**:
```typescript
ngOnInit(): void // Start countdown timer
ngOnDestroy(): void // Clear countdown timer
updateCountdown(): void // Update remaining time display
formatTime(seconds: number): string // Format seconds as HH:MM:SS
regenerateQR(): void // Emit event to regenerate QR
onClose(): void // Close display
```

**Template Elements**:
- QR code rendered using angularx-qrcode
- Topic name
- Generated code (8-character text)
- Expiration time (absolute)
- Countdown timer (relative)
- "Generate New Code" button (when expired)
- Close button

### QRCodeScannerComponent

**Purpose**: Camera-based QR code scanner for students

**Key Properties**:
```typescript
courseId: string;
scanning: boolean;
error: string | null;
success: boolean;
cameraPermissionDenied: boolean;
```

**Key Methods**:
```typescript
ngOnInit(): void // Initialize scanner
onCodeScanned(result: string): void // Handle scanned code
submitAttendance(code: string): void // Submit scan to API
handleCameraError(error: any): void // Handle camera errors
onClose(): void // Close scanner and release camera
```

**Template Elements**:
- Camera viewport using @zxing/ngx-scanner
- Scanning indicator overlay
- Success message display
- Error message display
- Permission denied instructions
- Close button

### AddStudentDialogComponent

**Purpose**: Dialog for manually adding students to attendance

**Key Properties**:
```typescript
courseId: string;
attendanceId: string;
form: FormGroup;
loading: boolean;
error: string | null;
```

**Form Fields**:
```typescript
studentIdInCourse: FormControl<string> // Required, student's course ID
```

**Key Methods**:
```typescript
onSubmit(): void // Validate and submit add student request
onClose(): void // Close dialog
```

**Validation Rules**:
- Student ID: required, pattern: alphanumeric with optional hyphens

### AttendanceTopicItemComponent

**Purpose**: Reusable component for displaying attendance topic

**Input Properties**:
```typescript
@Input() topic: AttendanceTopic;
@Input() expanded: boolean;
@Input() userRole: UserRole;
```

**Output Events**:
```typescript
@Output() toggle = new EventEmitter<void>();
@Output() delete = new EventEmitter<void>();
@Output() removeScan = new EventEmitter<string>();
@Output() addStudent = new EventEmitter<void>();
@Output() publishGrades = new EventEmitter<void>();
```

**Template Structure**:
- Header row with:
  - Chevron icon (rotates when expanded)
  - Topic name
  - Attended count badge
  - Points display
  - Publish Grades button
  - Delete icon
- Expanded content:
  - Student list with avatars/initials, names, IDs
  - Remove (×) button for each student
  - Add Student button at bottom

## Data Models

### attendance.model.ts

```typescript
export interface AttendanceTopic {
  id: string;
  topicName: string;
  totalNumberOfAttendedStudents: number;
  totalPoints: number;
  scans: AttendanceScan[];
}

export interface AttendanceScan {
  scanId: string;
  studentUserId: string;
  studentIdInCourse: string;
  studentFullName: string;
}

export interface GenerateQRCodeRequest {
  topicName: string;
  durationInMinutes: number;
  expectedNumberOfStudents: number;
  points?: number;
}

export interface QRCodeGenerationResponse {
  qrCodeId: string;
  generatedCode: string;
  expiresAt: string; // ISO 8601 datetime
  durationInMinutes: number;
  attendanceId: string;
  topicName: string;
}

export interface ScanQRCodeRequest {
  code: string;
}

export interface AddStudentRequest {
  studentIdInCourse: string;
}

export interface AttendanceApiResponse<T = null> {
  success: boolean;
  message: string;
  data?: T;
}

export interface AttendanceListResponse {
  success: boolean;
  data: AttendanceTopic[];
}

export interface StudentAttendanceView {
  topicName: string;
  totalPoints: number;
  hasAttended: boolean;
}
```

## API Service Implementation

### AttendanceApiService

**Location**: `src/app/features/course/api/attendance-api.service.ts`

**Methods**:

```typescript
@Injectable({
  providedIn: 'root'
})
export class AttendanceApiService {
  private baseUrl = `${environment.apiUrl}/api/course`;
  
  constructor(private http: HttpClient) {}

  generateQRCode(
    courseId: string, 
    request: GenerateQRCodeRequest
  ): Observable<AttendanceApiResponse<QRCodeGenerationResponse>> {
    return this.http.post<AttendanceApiResponse<QRCodeGenerationResponse>>(
      `${this.baseUrl}/${courseId}/attendance/generate`,
      request
    );
  }

  scanQRCode(
    courseId: string,
    request: ScanQRCodeRequest
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/scan`,
      request
    );
  }

  addStudentManually(
    courseId: string,
    attendanceId: string,
    request: AddStudentRequest
  ): Observable<AttendanceApiResponse> {
    return this.http.post<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/students`,
      request
    );
  }

  getAttendanceList(
    courseId: string
  ): Observable<AttendanceListResponse> {
    return this.http.get<AttendanceListResponse>(
      `${this.baseUrl}/${courseId}/attendance`
    );
  }

  getStudentScans(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse<AttendanceScan[]>> {
    return this.http.get<AttendanceApiResponse<AttendanceScan[]>>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans`
    );
  }

  deleteAttendanceTopic(
    courseId: string,
    attendanceId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}`
    );
  }

  removeScan(
    courseId: string,
    attendanceId: string,
    scanId: string
  ): Observable<AttendanceApiResponse> {
    return this.http.delete<AttendanceApiResponse>(
      `${this.baseUrl}/${courseId}/attendance/${attendanceId}/scans/${scanId}`
    );
  }
}
```

## State Management

### AttendanceStateService

**Location**: `src/app/features/course/services/attendance-state.service.ts`

**State Subjects**:

```typescript
@Injectable({
  providedIn: 'root'
})
export class AttendanceStateService {
  private attendanceTopicsSubject = new BehaviorSubject<AttendanceTopic[] | null>(null);
  attendanceTopics$ = this.attendanceTopicsSubject.asObservable();

  private loadingSubject = new BehaviorSubject<boolean>(false);
  loading$ = this.loadingSubject.asObservable();

  private errorSubject = new BehaviorSubject<string | null>(null);
  error$ = this.errorSubject.asObservable();

  private currentQRCodeSubject = new BehaviorSubject<QRCodeGenerationResponse | null>(null);
  currentQRCode$ = this.currentQRCodeSubject.asObservable();

  constructor(private attendanceApi: AttendanceApiService) {}

  loadAttendanceTopics(courseId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.attendanceApi.getAttendanceList(courseId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => this.attendanceTopicsSubject.next(res.data),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  generateQRCode(courseId: string, request: GenerateQRCodeRequest): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.attendanceApi.generateQRCode(courseId, request)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: (res) => {
          this.currentQRCodeSubject.next(res.data!);
          this.loadAttendanceTopics(courseId); // Refresh list
        },
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  scanQRCode(courseId: string, code: string): Observable<AttendanceApiResponse> {
    return this.attendanceApi.scanQRCode(courseId, { code });
  }

  addStudent(courseId: string, attendanceId: string, studentId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.attendanceApi.addStudentManually(courseId, attendanceId, { studentIdInCourse: studentId })
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAttendanceTopics(courseId),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  deleteTopic(courseId: string, attendanceId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.attendanceApi.deleteAttendanceTopic(courseId, attendanceId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAttendanceTopics(courseId),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  removeScan(courseId: string, attendanceId: string, scanId: string): void {
    this.loadingSubject.next(true);
    this.errorSubject.next(null);
    this.attendanceApi.removeScan(courseId, attendanceId, scanId)
      .pipe(finalize(() => this.loadingSubject.next(false)))
      .subscribe({
        next: () => this.loadAttendanceTopics(courseId),
        error: (err) => this.errorSubject.next(err.error?.message ?? err.message)
      });
  }

  clearCurrentQRCode(): void {
    this.currentQRCodeSubject.next(null);
  }

  clearError(): void {
    this.errorSubject.next(null);
  }
}
```

## Error Handling

### Error Categories

1. **Validation Errors (400)**
   - Display field-specific errors in forms
   - Show user-friendly messages for business rule violations

2. **Authentication Errors (401)**
   - Redirect to login page
   - Clear authentication state

3. **Authorization Errors (403)**
   - Display "You don't have permission" message
   - Suggest contacting course instructor

4. **Not Found Errors (404)**
   - Display "Resource not found" message
   - Offer to refresh or return to previous view

5. **Server Errors (500)**
   - Display generic error message
   - Log detailed error for debugging
   - Offer retry option

### Error Display Strategy

- Use Angular Material Snackbar for transient success/error messages
- Display form validation errors inline below fields
- Show error alert boxes for blocking errors that require user action
- Log all errors to console in development environment

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Form validation for existing topics
*For any* existing topic name selected in the QR generation form, the points field should not be required
**Validates: Requirements 1.2**

### Property 2: Form validation for new topics
*For any* new topic name entered in the QR generation form, the points field should be required and must accept only positive decimal numbers
**Validates: Requirements 1.3**

### Property 3: QR generation API request authentication
*For any* valid QR generation form submission, the system should send a POST request to the correct endpoint with the Bearer token in the Authorization header
**Validates: Requirements 1.4**

### Property 4: QR code display completeness
*For any* successful API response (201 Created) from QR generation, the system should display the QR code, expiration time, and generated code
**Validates: Requirements 1.5**

### Property 5: Validation error display
*For any* 400 Bad Request response from the API, the system should display appropriate validation error messages to the user
**Validates: Requirements 1.6**

### Property 6: QR code extraction
*For any* valid QR code detected by the camera, the system should correctly extract the 8-character generated code
**Validates: Requirements 2.3**

### Property 7: Scan API request authentication
*For any* extracted QR code, the system should send a POST request to the scan endpoint with the code and Bearer token
**Validates: Requirements 2.4**

### Property 8: Successful scan feedback
*For any* successful scan response (200 OK), the system should display a success message and deactivate the camera
**Validates: Requirements 2.5**

### Property 9: Attendance topic data display
*For any* list of attendance topics returned by the API, the system should render all topics with complete information
**Validates: Requirements 3.2**

### Property 10: Topic field completeness
*For any* attendance topic displayed, the system should show the topic name, number of attended students, and total points
**Validates: Requirements 3.3**

### Property 11: Topic expansion behavior
*For any* attendance topic, clicking on it should toggle between expanded and collapsed states
**Validates: Requirements 3.4**

### Property 12: Student information display
*For any* list of attended students, each student should be displayed with their ID in course, full name, and avatar/initials
**Validates: Requirements 3.5**

### Property 13: Expanded topic UI elements
*For any* expanded attendance topic, the system should display "Add Student" and "Publish Grades" buttons
**Validates: Requirements 3.6**

### Property 14: Add student API request
*For any* student ID entered in the add student form, the system should send a POST request to the correct endpoint with authentication
**Validates: Requirements 4.2**

### Property 15: Successful student addition
*For any* successful add student response (200 OK), the system should add the student to the displayed list and show a success message
**Validates: Requirements 4.3**

### Property 16: Scan removal API request
*For any* scan removal confirmation, the system should send a DELETE request to the correct endpoint with authentication
**Validates: Requirements 5.2**

### Property 17: Successful scan removal
*For any* successful scan removal response (200 OK), the system should remove the student from the displayed list and show a success message
**Validates: Requirements 5.3**

### Property 18: Topic deletion API request
*For any* topic deletion confirmation, the system should send a DELETE request to the correct endpoint with authentication
**Validates: Requirements 6.2**

### Property 19: Successful topic deletion
*For any* successful topic deletion response (200 OK), the system should remove the topic from the displayed list and show a success message
**Validates: Requirements 6.3**

### Property 20: Student attendance view fields
*For any* attendance topic displayed in student view, the system should show topic name, total points, and attendance status
**Validates: Requirements 7.2**

### Property 21: Attended status display
*For any* topic that a student has attended, the system should display an "Attended" indicator
**Validates: Requirements 7.3**

### Property 22: Not attended status display
*For any* topic that a student has not attended, the system should display a "Not Attended" indicator
**Validates: Requirements 7.4**

### Property 23: Student data privacy
*For any* student viewing the attendance list, the system should not display other students' attendance information
**Validates: Requirements 7.5**

### Property 24: Grade publication trigger
*For any* confirmed grade publication action, the system should trigger the grade publication for the associated grade item
**Validates: Requirements 8.2**

### Property 25: Grade publication success feedback
*For any* successful grade publication, the system should display a success message
**Validates: Requirements 8.3**

### Property 26: QR code expiration display
*For any* displayed QR code, the system should show both the absolute expiration date/time and the calculated remaining time
**Validates: Requirements 9.1, 9.2**

### Property 27: API request authentication
*For any* API request sent by the system, the Authorization header should include the Bearer token
**Validates: Requirements 10.1**

### Property 28: Error message sanitization
*For any* error displayed to the user, the system should not expose sensitive information such as stack traces or internal details
**Validates: Requirements 10.4**

### Property 29: Chevron indicator display
*For any* displayed attendance topic, the system should show a chevron icon indicating its collapse/expand state
**Validates: Requirements 11.1**

### Property 30: Topic expansion with chevron rotation
*For any* collapsed topic that is clicked, the system should expand it and rotate the chevron icon
**Validates: Requirements 11.2**

### Property 31: Topic collapse with chevron rotation
*For any* expanded topic that is clicked, the system should collapse it and rotate the chevron icon back
**Validates: Requirements 11.3**

### Property 32: Student list display when expanded
*For any* expanded topic, the system should display the full list of student scans
**Validates: Requirements 11.4**

### Property 33: Student list hiding when collapsed
*For any* collapsed topic, the system should hide the list of student scans
**Validates: Requirements 11.5**

### Property 34: Attendance state management
*For any* attendance data loaded from the API, the system should store it in the attendance state service
**Validates: Requirements 12.2**

### Property 35: View state persistence
*For any* navigation away from the attendance tab, the system should preserve the current view state (expanded topics, scroll position)
**Validates: Requirements 12.3**

### Property 36: Reactive state updates
*For any* attendance data change, the system should update the local state without requiring a page refresh
**Validates: Requirements 12.4**

### Property 37: Camera resource cleanup
*For any* scanner close action, the system should release the camera resource
**Validates: Requirements 13.5**

## Testing Strategy

### Unit Tests

Unit tests will verify individual components and services in isolation using Angular's testing utilities and Jasmine:

**AttendanceApiService Tests**:
- Test each API method with HttpClientTestingModule
- Verify correct endpoint URLs are called
- Verify request payloads match expected format
- Verify responses are correctly typed

**AttendanceStateService Tests**:
- Test state updates when API calls succeed
- Test error state when API calls fail
- Test loading state transitions
- Verify observables emit correct values

**GenerateQRDialogComponent Tests**:
- Test form validation rules
- Test conditional points field requirement
- Test successful form submission
- Test error display

**QRCodeScannerComponent Tests**:
- Test camera initialization
- Test code extraction from scan result
- Test error handling for camera permissions
- Test successful attendance recording

**AttendanceComponent Tests**:
- Test role-based view rendering
- Test topic expansion/collapse
- Test dialog opening methods
- Test delete confirmations

### Integration Tests

Integration tests verify the interaction between components and services:

- Test attendance data flow from API through state service to component
- Test QR generation workflow end-to-end
- Test student scan workflow end-to-end
- Test manual student addition workflow
- Test topic deletion with confirmation

### Property-Based Testing

Property-based testing is not applicable for this feature as it primarily involves UI interactions and API integrations rather than complex algorithmic logic that benefits from generative testing.

### End-to-End Tests (Optional)

E2E tests using Cypress or Protractor can verify complete user workflows:

- Instructor generates QR code and views it
- Student scans QR code and receives confirmation
- Instructor manually adds student to attendance
- Instructor views attendance list with correct data
- Instructor deletes attendance topic

## Dependencies

### External Libraries

**angularx-qrcode** (^18.0.0):
- Purpose: Generate QR codes in Angular components
- Usage: Display generated attendance codes as scannable QR images
- Installation: `npm install angularx-qrcode`

**@zxing/ngx-scanner** (^latest):
- Purpose: Access device camera and decode QR codes
- Usage: Enable students to scan QR codes using their device camera
- Installation: `npm install @zxing/library @zxing/ngx-scanner`

**@angular/material** (existing):
- Purpose: UI components for dialogs, buttons, forms
- Usage: Consistent Material Design UI elements

**rxjs** (existing):
- Purpose: Reactive state management
- Usage: BehaviorSubjects for attendance state

### Angular Modules

- CommonModule: Directives like ngIf, ngFor
- ReactiveFormsModule: Reactive form handling
- HttpClientModule: HTTP communication
- RouterModule: Navigation (if needed)
- QRCodeModule: From angularx-qrcode
- ZXingScannerModule: From @zxing/ngx-scanner

## UI/UX Considerations

### Instructor View

- Clean, scannable list of attendance topics
- Clear visual distinction between collapsed and expanded states
- Prominent "Generate QR Code" button
- Easy access to "Add Student" and "Publish Grades" functions
- Confirmation dialogs for destructive actions (delete topic, remove scan)
- Real-time updates when students scan codes

### Student View

- Prominent "Scan QR Code" button
- Clear success/error feedback after scanning
- Simple list showing which topics the student has attended
- No access to other students' attendance data

### Responsive Design

- Mobile-first approach for student scanning experience
- Tablet-optimized instructor view for classroom use
- Desktop view with expanded information density
- Camera scanner optimized for portrait orientation

### Accessibility

- Semantic HTML structure
- ARIA labels for interactive elements
- Keyboard navigation support
- Screen reader friendly error messages
- High contrast mode support
- Focus management in dialogs

## Security Considerations

### Authentication

- All API requests include Bearer token in Authorization header
- HTTP interceptor automatically attaches token
- 401 responses trigger logout and redirect to login

### Authorization

- Backend enforces role-based access control
- Frontend hides unauthorized UI elements but relies on backend for enforcement
- Students cannot access instructor-only endpoints
- Instructors cannot scan QR codes (prevented by backend)

### Data Validation

- Frontend validation prevents obvious invalid input
- Backend validation is the source of truth
- Never trust client-side validation alone
- Sanitize all user input before sending to API

### QR Code Security

- Generated codes are single-use (if backend implements this)
- Codes expire after specified duration
- Codes are tied to specific course and attendance topic
- Backend validates all scan attempts

## Performance Considerations

### Optimizations

- Lazy load QR code scanner component
- Use OnPush change detection strategy where possible
- Debounce search inputs if filtering is added
- Cache attendance list to avoid repeated API calls
- Unsubscribe from observables in ngOnDestroy

### Camera Performance

- Release camera resources immediately when scanner closes
- Handle camera errors gracefully
- Provide feedback during camera initialization
- Optimize scanner resolution for QR code reading

### Bundle Size

- Lazy load attendance feature module
- Tree-shake unused code
- Use production build for smaller bundle
- Consider code splitting for large dependencies

## Deployment Considerations

### Environment Configuration

- API base URL configured per environment (dev, staging, prod)
- Feature flags for gradual rollout if needed
- Logging level configured per environment

### Browser Support

- Test camera access on major browsers (Chrome, Firefox, Safari, Edge)
- Provide fallback message for unsupported browsers
- Test QR code display across different screen sizes

### Mobile Considerations

- Test camera permissions on iOS and Android
- Verify QR scanner works on mobile browsers
- Test responsive layouts on various device sizes
- Consider native app integration if needed

## Future Enhancements

1. **Bulk Import**: Allow instructors to bulk import students from CSV
2. **Export Reports**: Export attendance data as CSV or PDF
3. **Analytics**: Show attendance trends and statistics
4. **Notifications**: Real-time notifications when students scan
5. **Geolocation**: Verify student location when scanning
6. **Attendance Codes**: Alternative to QR codes for students without cameras
7. **Recurring Topics**: Auto-generate QR codes for recurring sessions
8. **Attendance Policies**: Configure late arrival penalties
9. **Excused Absences**: Mark absences as excused with reason
10. **Integration**: Sync attendance with external systems (LMS, SIS)
