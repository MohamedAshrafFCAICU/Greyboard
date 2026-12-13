import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/avatar_upload_input.dart';
import '../entities/user_profile.dart';

/// Payload submitted to `PUT /api/user/profile`.
class UpdateProfileParams extends Equatable {
  final String firstName;
  final String lastName;
  final String? phoneNumber;
  final String country;
  final DateTime dateOfBirth;
  final String? title;

  const UpdateProfileParams({
    required this.firstName,
    required this.lastName,
    this.phoneNumber,
    required this.country,
    required this.dateOfBirth,
    this.title,
  });

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    phoneNumber,
    country,
    dateOfBirth,
    title,
  ];
}

/// Payload submitted to `POST /api/user/change-password`.
class ChangePasswordParams extends Equatable {
  final String currentPassword;
  final String newPassword;
  final String confirmNewPassword;

  const ChangePasswordParams({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmNewPassword,
  });

  @override
  List<Object?> get props => [currentPassword, newPassword, confirmNewPassword];
}

/// Domain repository contract for user profile, avatar management, and
/// account security mutations.
abstract class IProfileRepository {
  Future<Either<Failure, UserProfile?>> getCachedProfile();

  Future<Either<Failure, UserProfile>> getProfile({bool forceRefresh = false});

  Future<Either<Failure, UserProfile>> updateProfile(
    UpdateProfileParams params,
  );

  Future<Either<Failure, UserProfile>> uploadProfilePicture(
    AvatarUploadInput input,
  );

  Future<Either<Failure, UserProfile>> deleteProfilePicture();

  Future<Either<Failure, String>> changeEmail(String newEmail);

  Future<Either<Failure, String>> changePassword(ChangePasswordParams params);

  Stream<UserProfile> get profileUpdates;

  void resetHydration();
}
