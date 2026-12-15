import 'package:equatable/equatable.dart';

/// Domain Layer failures returned via dartz `Either<Failure, T>`.
abstract class Failure extends Equatable {
  final String message;

  const Failure([this.message = 'An unexpected error occurred']);

  /// True for transient offline / transport failures that have no HTTP response
  /// and no server error code (`NetworkFailure` or transport `ServerFailure`).
  bool get isPassiveConnectivityFailure {
    if (this is NetworkFailure) return true;
    final self = this;
    return self is ServerFailure &&
        self.statusCode == null &&
        self.errorCode == null &&
        self.message.toLowerCase().contains('internet connection');
  }

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  final String? errorCode;
  final int? statusCode;

  const ServerFailure([super.message, this.errorCode, this.statusCode]);

  @override
  List<Object?> get props => [message, errorCode, statusCode];
}

class NotFoundFailure extends ServerFailure {
  const NotFoundFailure([super.message]);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message]);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message]);
}

class AuthFailure extends Failure {
  const AuthFailure([super.message]);
}

class AuthCancelledFailure extends Failure {
  const AuthCancelledFailure([super.message = 'Sign-in cancelled']);
}

class ValidationFailure extends Failure {
  final Map<String, List<String>>? fieldErrors;

  const ValidationFailure(super.message, {this.fieldErrors});

  @override
  List<Object?> get props => [message, fieldErrors];
}

class EmailNotConfirmedFailure extends Failure {
  const EmailNotConfirmedFailure([
    super.message = 'Please confirm your email address before signing in.',
  ]);
}

class RateLimitFailure extends Failure {
  final int? retryAfterSeconds;

  const RateLimitFailure(super.message, {this.retryAfterSeconds});

  @override
  List<Object?> get props => [message, retryAfterSeconds];
}

class OtpAttemptsExceededFailure extends Failure {
  const OtpAttemptsExceededFailure([
    super.message =
        'Maximum verification attempts exceeded. Please request a new code.',
  ]);
}

enum MediaInputErrorCode {
  unreadable,
  emptyFile,
  disallowedExtension,
  suspiciousFileName,
  fileTooLarge,
  invalidSignature,
}

class MediaInputFailure extends Failure {
  final MediaInputErrorCode code;

  const MediaInputFailure(this.code, [super.message = 'Invalid media file']);

  @override
  List<Object?> get props => [message, code];
}

/// Typed domain failure emitted when `POST /api/course/join` returns a
/// `422` response indicating that the course requires a manual Student ID.
class StudentIdRequiredFailure extends Failure {
  const StudentIdRequiredFailure([
    super.message = 'This course requires you to enter your student ID.',
  ]);
}

/// Typed domain failure emitted when joining a course requires an entry code.
class EntryCodeRequiredFailure extends Failure {
  const EntryCodeRequiredFailure([
    super.message = 'This course requires an entry code to join.',
  ]);
}

/// Typed domain failure emitted when access to a course is revoked (`403`),
/// missing (`404`), or deleted (`CourseDeleted`), triggering immediate local
/// cache purge and workspace exit.
class CourseAccessRevokedFailure extends Failure {
  const CourseAccessRevokedFailure([
    super.message = 'You no longer have access to this course.',
  ]);
}

/// Typed domain failure emitted when encrypted offline vault storage would
/// exceed the device quota limit.
class OfflineVaultQuotaFailure extends Failure {
  final int usedBytes;
  final int estimatedAdditionalBytes;
  final int limitBytes;

  const OfflineVaultQuotaFailure({
    required this.usedBytes,
    required this.estimatedAdditionalBytes,
    required this.limitBytes,
    String message = 'Offline vault storage limit exceeded.',
  }) : super(message);

  @override
  List<Object?> get props => [
    message,
    usedBytes,
    estimatedAdditionalBytes,
    limitBytes,
  ];
}

/// Typed domain failure emitted when the user cancels an active offline sync.
class OfflineVaultCancelledFailure extends Failure {
  const OfflineVaultCancelledFailure([
    super.message = 'Offline download cancelled.',
  ]);
}
