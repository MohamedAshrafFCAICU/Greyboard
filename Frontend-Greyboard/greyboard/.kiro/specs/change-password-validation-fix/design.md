# Design Document

## Overview

This design addresses two critical validation issues in the Change Password Component:

1. Password complexity validation errors (regex pattern failures) are not properly displayed to users
2. Users can set their new password to be the same as their current password without receiving an error

The solution involves refactoring the error display logic in the template to show appropriate validation messages and ensuring the validation order prioritizes the most actionable feedback.

## Architecture

The change password feature follows Angular's reactive forms pattern with custom validators. The architecture consists of:

- **Component Layer**: `ChangePasswordComponent` manages form state, validation, and user interactions
- **Service Layer**: `ProfileService` handles business logic and API communication
- **API Layer**: `ProfileApiService` manages HTTP requests to the backend
- **Template Layer**: HTML template displays form controls and validation feedback

The fix will be isolated to the component's template and potentially minor adjustments to the validation logic order.

## Components and Interfaces

### Existing Components (No Changes Required)

**ChangePasswordComponent**
- Already implements `passwordsDifferent` validator to check if new password matches current password
- Already implements `passwordsMatch` validator to check if new password matches confirmation
- Already has password complexity validation via `Validators.pattern()`
- Already has visual indicators for password requirements (hasUppercase, hasLowercase, etc.)

### Template Changes Required

**Error Display Logic**
The current template uses `@else if` chains which prevent multiple errors from being considered. The new logic will:

1. Check for `required` error first (highest priority)
2. Check for `samePassword` error second (security concern)
3. Check for `pattern` or `minlength` errors third (complexity requirements)
4. Check for `backend` errors last (server-side validation)

## Data Models

No changes to data models are required. The existing interfaces in `profile.model.ts` are sufficient:

```typescript
interface ChangePasswordRequest {
  currentPassword: string;
  newPassword: string;
  confirmNewPassword: string;
}
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system-essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*


Property 1: Form invalid when passwords match
*For any* form state where the current password value equals the new password value, the form's valid property should be false
**Validates: Requirements 2.2**

Property 2: Validation updates on input change
*For any* form state transition where an invalid field becomes valid, the form control's error state should update to reflect the new validity
**Validates: Requirements 2.3, 3.3**

## Error Handling

### Client-Side Validation Errors

The component already handles client-side validation through Angular's reactive forms. The fix ensures proper error message display:

1. **Required Field Errors**: Shown when fields are empty and touched
2. **Same Password Error**: Shown when new password matches current password
3. **Complexity Errors**: Shown when password doesn't meet pattern requirements
4. **Mismatch Error**: Shown when new password and confirmation don't match

### Server-Side Validation Errors

The component already handles backend errors by:
- Mapping backend field names to form control names
- Setting backend errors on the appropriate form controls
- Displaying backend error messages in the template

No changes are required to the error handling logic itself, only to the template's error display order.

## Testing Strategy

### Unit Testing

Unit tests will verify:
- The `passwordsDifferent` validator returns `{ samePassword: true }` when passwords match
- The `passwordsDifferent` validator returns `null` when passwords differ
- Form validity is false when new password matches current password
- Error messages are displayed in the correct priority order
- Visual password requirement indicators update correctly

### Property-Based Testing

This feature involves UI validation logic that is better suited to example-based unit tests rather than property-based tests. The validation rules are deterministic and the test cases are well-defined (specific password patterns, specific error states).

Property-based testing would be more applicable if we were testing password hashing algorithms, cryptographic functions, or complex state machines with many possible transitions. For this validation fix, comprehensive unit tests provide better coverage.

## Implementation Approach

### Template Error Display Refactoring

The current template uses `@else if` chains which create a waterfall effect where only the first matching error is shown:

```html
@if (f['newPassword'].errors?.['required']) { ... }
@else if (f['newPassword'].errors?.['samePassword']) { ... }
@else if (f['newPassword'].errors?.['backend']) { ... }
@else if (f['newPassword'].errors?.['minlength'] || f['newPassword'].errors?.['pattern']) { ... }
```

The fix will maintain the `@else if` structure but reorder the conditions to prioritize the most actionable errors:

1. **Required** (highest priority - field is empty)
2. **Same Password** (security concern - must be different)
3. **Pattern/MinLength** (complexity requirements)
4. **Backend** (server-side validation)

This ensures users see the most relevant error first, and once they fix it, they'll see the next error if one exists.

### No Component Logic Changes Required

The component's TypeScript logic is already correct:
- The `passwordsDifferent` validator properly checks if passwords match
- The validator is already attached to the `newPassword` control
- The form's validity state already reflects all validation errors

The issue is purely in the template's error display logic, not in the validation logic itself.
