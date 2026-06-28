# Implementation Plan

- [x] 1. Install dependencies and set up attendance models





  - Install angularx-qrcode package
  - Install @zxing/library and @zxing/ngx-scanner packages
  - Create attendance.model.ts with all TypeScript interfaces
  - _Requirements: All requirements (foundational)_

- [x] 2. Create AttendanceApiService





  - [x] 2.1 Implement API service methods


    - Create attendance-api.service.ts in api folder
    - Implement generateQRCode() method
    - Implement scanQRCode() method
    - Implement addStudentManually() method
    - Implement getAttendanceList() method
    - Implement getStudentScans() method
    - Implement deleteAttendanceTopic() method
    - Implement removeScan() method
    - Ensure all methods include proper type definitions
    - _Requirements: 1.4, 2.4, 3.1, 4.2, 5.2, 6.2_

  - [ ]* 2.2 Write unit tests for API service
    - Test each API method with HttpClientTestingModule
    - Verify correct endpoint URLs
    - Verify request payloads
    - Verify response types
    - _Requirements: 1.4, 2.4, 3.1, 4.2, 5.2, 6.2_
2
- [x] 3. Create AttendanceStateService




  - [x] 3.1 Implement state management


    - Create attendance-state.service.ts in services folder
    - Create BehaviorSubjects for attendance topics, loading, error, currentQRCode
    - Implement loadAttendanceTopics() method
    - Implement generateQRCode() method
    - Implement scanQRCode() method
    - Implement addStudent() method
    - Implement deleteTopic() method
    - Implement removeScan() method
    - Implement state clearing methods
    - _Requirements: 12.2, 12.4_

  - [ ]* 3.2 Write unit tests for state service
    - Test state updates on successful API calls
    - Test error state handling
    - Test loading state transitions
    - Verify observables emit correct values
    - _Requirements: 12.2, 12.4_

- [-] 4. Create main AttendanceComponent









  - [x] 4.1 Implement component logic








    - Update attendance.component.ts with properties and methods
    - Inject AttendanceStateService and CourseStateService
    - Implement ngOnInit() to load attendance data
    - Implement role-based view logic
    - Implement topic expansion/collapse logic
    - Implement dialog opening methods
    - Subscribe to state observables
    - _Requirements: 3.1, 3.2, 3.3, 3.4, 7.1, 11.1, 11.2, 11.3, 12.1_

  - [x] 4.2 Create component template







    - Create instructor view with Generate QR Code button
    - Create student view with Scan QR Code button
    - Implement topic list display with expand/collapse
    - Add loading spinner
    - Add error message display
    - Add empty state message
    - _Requirements: 1.1, 2.1, 3.2, 3.3, 3.7_

  - [x] 4.3 Add component styles





    - Style the topic list layout
    - Style expand/collapse chevron animations
    - Style student list display
    - Style buttons and actions
    - Ensure responsive design
    - _Requirements: UI/UX considerations_

  - [ ]* 4.4 Write unit tests for attendance component
    - Test role-based view rendering
    - Test topic expansion/collapse
    - Test dialog opening
    - Test delete confirmations
    - _Requirements: 3.4, 11.1, 11.2, 11.3_

- [x] 5. Checkpoint - Ensure all tests pass






  - Ensure all tests pass, ask the user if questions arise.

- [x] 6. Create GenerateQRDialogComponent





  - [x] 6.1 Implement dialog component


    - Create generate-qr-dialog folder in attendance tab
    - Create component with reactive form
    - Implement form fields: topicName, durationInMinutes, expectedNumberOfStudents, points
    - Implement conditional points validation (required for new topics)
    - Implement form submission logic
    - Emit events to parent component
    - _Requirements: 1.1, 1.2, 1.3, 1.4_

  - [x] 6.2 Create dialog template


    - Create Material dialog layout
    - Add form fields with validation
    - Add topic name dropdown/input
    - Add conditional points field
    - Add submit and cancel buttons
    - Display validation errors
    - _Requirements: 1.1, 1.6_

  - [x] 6.3 Add dialog styles



    - Style form layout
    - Style validation error messages
    - Ensure mobile responsiveness
    - _Requirements: UI/UX considerations_

  - [ ]* 6.4 Write unit tests for generate QR dialog
    - Test form validation rules
    - Test conditional points requirement
    - Test form submission
    - Test error display
    - _Requirements: 1.2, 1.3_

  - [ ]* 6.5 Write property test for form validation
    - **Property 1: Form validation for existing topics**
    - **Validates: Requirements 1.2**

  - [ ]* 6.6 Write property test for new topic validation
    - **Property 2: Form validation for new topics**
    - **Validates: Requirements 1.3**

- [x] 7. Create QRCodeDisplayComponent





  - [x] 7.1 Implement QR display component


    - Create qr-code-display folder in attendance tab
    - Create component to receive QRCodeGenerationResponse
    - Import and configure QRCodeModule
    - Implement countdown timer logic
    - Implement timer cleanup in ngOnDestroy
    - Add regenerate QR event emitter
    - _Requirements: 1.5, 9.1, 9.2, 9.3, 9.4_

  - [x] 7.2 Create QR display template


    - Display QR code using angularx-qrcode
    - Show topic name
    - Show generated code text
    - Show expiration datetime
    - Show countdown timer
    - Add "Generate New Code" button when expired
    - Add close button
    - _Requirements: 1.5, 9.1, 9.2, 9.4_

  - [x] 7.3 Add QR display styles



    - Center QR code display
    - Style expiration and countdown text
    - Style regenerate button
    - Ensure mobile responsiveness
    - _Requirements: UI/UX considerations_

  - [ ]* 7.4 Write unit tests for QR display
    - Test countdown calculation
    - Test expired state display
    - Test timer cleanup
    - _Requirements: 9.2, 9.3_

  - [ ]* 7.5 Write property test for QR display completeness
    - **Property 4: QR code display completeness**
    - **Validates: Requirements 1.5**

  - [ ]* 7.6 Write property test for expiration display
    - **Property 26: QR code expiration display**
    - **Validates: Requirements 9.1, 9.2**

- [x] 8. Create QRCodeScannerComponent





  - [x] 8.1 Implement scanner component


    - Create qr-code-scanner folder in attendance tab
    - Create component with camera access logic
    - Import and configure ZXingScannerModule
    - Implement onCodeScanned() handler
    - Implement camera error handling
    - Implement camera resource cleanup
    - Call AttendanceStateService.scanQRCode()
    - _Requirements: 2.2, 2.3, 2.4, 2.5, 13.2, 13.3, 13.4, 13.5_

  - [x] 8.2 Create scanner template


    - Add zxing-scanner component
    - Add scanning indicator overlay
    - Add success message display
    - Add error message display
    - Add permission denied instructions
    - Add close button
    - _Requirements: 2.2, 2.3, 2.5, 13.2_

  - [x] 8.3 Add scanner styles


    - Style camera viewport
    - Style overlay indicators
    - Style success/error messages
    - Optimize for portrait orientation
    - _Requirements: UI/UX considerations_

  - [ ]* 8.4 Write unit tests for QR scanner
    - Test camera initialization
    - Test code extraction
    - Test error handling
    - Test camera cleanup
    - _Requirements: 2.3, 13.5_

  - [ ]* 8.5 Write property test for code extraction
    - **Property 6: QR code extraction**
    - **Validates: Requirements 2.3**

  - [ ]* 8.6 Write property test for scan API request
    - **Property 7: Scan API request authentication**
    - **Validates: Requirements 2.4**

  - [ ]* 8.7 Write property test for camera cleanup
    - **Property 37: Camera resource cleanup**
    - **Validates: Requirements 13.5**

- [x] 9. Create AddStudentDialogComponent











  - [x] 9.1 Implement add student dialog




    - Create add-student-dialog folder in attendance tab
    - Create component with reactive form
    - Implement studentIdInCourse form field
    - Implement form validation
    - Implement form submission logic
    - Call AttendanceStateService.addStudent()
    - _Requirements: 4.1, 4.2_

  - [x] 9.2 Create add student template


    - Create Material dialog layout
    - Add student ID input field
    - Add validation error display
    - Add submit and cancel buttons
    - _Requirements: 4.1, 4.4, 4.5, 4.6_

  - [x] 9.3 Add add student styles


    - Style form layout
    - Style validation messages
    - Ensure mobile responsiveness
    - _Requirements: UI/UX considerations_

  - [ ]* 9.4 Write unit tests for add student dialog
    - Test form validation
    - Test form submission
    - Test error display
    - _Requirements: 4.2, 4.3_

  - [ ]* 9.5 Write property test for add student API request
    - **Property 14: Add student API request**
    - **Validates: Requirements 4.2**

- [x] 10. Create AttendanceTopicItemComponent





  - [x] 10.1 Implement topic item component


    - Create attendance-topic-item folder in attendance tab
    - Create component with Input/Output properties
    - Implement expand/collapse logic
    - Implement event emitters for actions
    - _Requirements: 3.3, 3.4, 3.5, 3.6, 11.1, 11.2, 11.3, 11.4, 11.5_

  - [x] 10.2 Create topic item template


    - Create header row with chevron, name, count, points, buttons
    - Create expanded content with student list
    - Add "Add Student" button in expanded view
    - Add "Publish Grades" button
    - Add delete icon
    - Add remove (×) button for each student
    - Display student avatars/initials
    - _Requirements: 3.3, 3.5, 3.6_

  - [x] 10.3 Add topic item styles


    - Style header layout
    - Style chevron rotation animation
    - Style student list display
    - Style action buttons
    - Ensure responsive design
    - _Requirements: UI/UX considerations_

  - [ ]* 10.4 Write unit tests for topic item
    - Test expand/collapse behavior
    - Test event emissions
    - Test conditional rendering
    - _Requirements: 11.2, 11.3_

  - [ ]* 10.5 Write property test for topic field completeness
    - **Property 10: Topic field completeness**
    - **Validates: Requirements 3.3**

  - [ ]* 10.6 Write property test for student information display
    - **Property 12: Student information display**
    - **Validates: Requirements 3.5**

- [x] 11. Implement error handling and feedback





  - [x] 11.1 Add error message display


    - Display API errors in components
    - Show validation errors inline
    - Show success messages using snackbar
    - Handle 400, 401, 403, 404, 500 errors appropriately
    - _Requirements: 1.6, 1.7, 2.6, 2.7, 2.8, 4.4, 4.5, 4.6, 5.4, 5.5, 6.4, 6.5, 8.4, 10.4_

  - [x] 11.2 Add confirmation dialogs




    - Implement confirmation before deleting topic
    - Implement confirmation before removing scan
    - Implement confirmation before publishing grades
    - _Requirements: 5.1, 6.1, 8.1_

  - [x] 11.3 Implement authentication error handling


    - Redirect to login on 401 Unauthorized
    - Display authorization error on 403 Forbidden
    - _Requirements: 10.2, 10.3_

  - [ ]* 11.4 Write property test for error sanitization
    - **Property 28: Error message sanitization**
    - **Validates: Requirements 10.4**

- [x] 12. Implement student view functionality





  - [x] 12.1 Create student attendance view


    - Filter topics to show only student-relevant data
    - Display topic name and points
    - Display attendance status (attended/not attended)
    - Hide other students' data
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5_

  - [x] 12.2 Add student view styles


    - Style attendance status indicators
    - Style topic cards for students
    - Ensure mobile-first design
    - _Requirements: UI/UX considerations_

  - [ ]* 12.3 Write property test for student data privacy
    - **Property 23: Student data privacy**
    - **Validates: Requirements 7.5**

  - [ ]* 12.4 Write property test for student view fields
    - **Property 20: Student attendance view fields**
    - **Validates: Requirements 7.2**

- [x] 13. Implement instructor actions






  - [x] 13.1 Implement delete topic functionality


    - Add delete button to topics
    - Show confirmation dialog
    - Call AttendanceStateService.deleteTopic()
    - Update UI after successful deletion
    - _Requirements: 6.1, 6.2, 6.3_

  - [x] 13.2 Implement remove scan functionality


    - Add remove button to student scans
    - Show confirmation dialog
    - Call AttendanceStateService.removeScan()
    - Update UI after successful removal
    - _Requirements: 5.1, 5.2, 5.3_

  - [x] 13.3 Implement publish grades functionality




    - Add "Publish Grades" button
    - Show confirmation dialog
    - Trigger grade publication
    - Display success/error feedback
    - _Requirements: 8.1, 8.2, 8.3, 8.4_

  - [ ]* 13.4 Write property test for topic deletion
    - **Property 19: Successful topic deletion**
    - **Validates: Requirements 6.3**

  - [ ]* 13.5 Write property test for scan removal
    - **Property 17: Successful scan removal**
    - **Validates: Requirements 5.3**

- [x] 14. Checkpoint - Ensure all tests pass





  - Ensure all tests pass, ask the user if questions arise.

- [x] 15. Add accessibility features








  - [x] 15.1 Add ARIA labels and roles

    - Add aria-labels to buttons and interactive elements
    - Add aria-expanded to collapsible topics
    - Add aria-live regions for dynamic content
    - Add proper heading hierarchy
    - _Requirements: Accessibility considerations_


  - [x] 15.2 Implement keyboard navigation


    - Ensure all actions are keyboard accessible
    - Add focus management in dialogs
    - Add keyboard shortcuts where appropriate
    - Test tab navigation flow
    - _Requirements: Accessibility considerations_


  - [x] 15.3 Ensure screen reader compatibility

    - Test with screen reader software
    - Add descriptive labels
    - Ensure error messages are announced
    - Ensure success messages are announced
    - _Requirements: Accessibility considerations_

- [x] 16. Optimize performance






  - [x] 16.1 Implement performance optimizations

    - Use OnPush change detection strategy where possible
    - Implement virtual scrolling for large attendance lists (if needed)
    - Lazy load QR scanner component
    - Unsubscribe from observables in ngOnDestroy
    - _Requirements: Performance considerations_

  - [x] 16.2 Test on various devices


    - Test camera scanning on mobile devices
    - Test responsive layouts on tablets
    - Test desktop view
    - Verify performance on low-end devices
    - _Requirements: UI/UX considerations_

- [ ] 17. Integration testing and polish









  - [ ] 17.1 End-to-end testing
    - Test complete QR generation workflow
    - Test complete scanning workflow
    - Test manual student addition workflow
    - Test topic deletion workflow
    - Test role-based access
    - _Requirements: All requirements_

  - [ ] 17.2 Final UI/UX polish
    - Review and refine animations
    - Ensure consistent styling
    - Verify loading states
    - Verify error states
    - Test edge cases (empty liscts, network errors, etc.)
    - _Requirements: UI/UX considerations_

  - [ ] 17.3 Documentation
    - Add JSDoc comments to public methods
    - Document component inputs and outputs
    - Add README if needed
    - Document any configuration needed
    - _Requirements: All requirements_

- [ ] 18. Final Checkpoint - Ensure all tests pass
  - Ensure all tests pass, ask the user if questions arise.
