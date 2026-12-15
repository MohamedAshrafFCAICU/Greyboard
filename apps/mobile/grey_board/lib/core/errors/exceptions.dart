/// Typed exceptions thrown across Data Layer components and data sources.
class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  final Map<String, List<String>>? validationErrors;

  const ServerException(
    this.message, {
    this.statusCode,
    this.errorCode,
    this.validationErrors,
  });

  @override
  String toString() => 'ServerException($statusCode): $message';
}

class CacheException implements Exception {
  final String message;

  const CacheException(this.message);

  @override
  String toString() => 'CacheException: $message';
}

class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => 'AuthException: $message';
}

class EmailNotConfirmedException extends ServerException {
  const EmailNotConfirmedException([
    super.message =
        'Email is not confirmed. Please confirm your email before logging in.',
  ]) : super(statusCode: 400, errorCode: 'EMAIL_NOT_CONFIRMED');
}

class RateLimitException extends ServerException {
  final int? retryAfterSeconds;

  const RateLimitException(super.message, {this.retryAfterSeconds})
    : super(statusCode: 429, errorCode: 'TOO_MANY_REQUESTS');
}

class OtpAttemptsExceededException extends ServerException {
  const OtpAttemptsExceededException([
    super.message =
        'Maximum verification attempts exceeded. Please request a new code.',
  ]) : super(statusCode: 400, errorCode: 'OTP_ATTEMPTS_EXCEEDED');
}

class StudentIdRequiredException extends ServerException {
  const StudentIdRequiredException([
    super.message = 'This course requires you to enter your student ID.',
  ]) : super(statusCode: 422, errorCode: 'STUDENT_ID_REQUIRED');
}

class EntryCodeRequiredException extends ServerException {
  const EntryCodeRequiredException([
    super.message = 'This course requires an entry code to join.',
  ]) : super(statusCode: 422, errorCode: 'ENTRY_CODE_REQUIRED');
}

class CourseAccessRevokedException extends ServerException {
  const CourseAccessRevokedException([
    super.message = 'You no longer have access to this course.',
    int? statusCode,
  ]) : super(statusCode: statusCode ?? 403, errorCode: 'COURSE_ACCESS_REVOKED');
}
