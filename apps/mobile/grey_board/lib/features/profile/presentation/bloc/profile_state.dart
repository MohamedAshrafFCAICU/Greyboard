import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/user_profile.dart';

enum ProfileStatus { initial, loading, loaded, error }

enum ProfileActionOrigin {
  none,
  load,
  updateProfile,
  uploadAvatar,
  deleteAvatar,
}

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserProfile? profile;
  final bool isRefreshing;
  final bool isSavingProfile;
  final bool isUploadingAvatar;
  final String? avatarCacheVersion;
  final ProfileActionOrigin actionOrigin;
  final String? actionMessage;
  final String? actionError;
  final MediaInputErrorCode? mediaErrorCode;
  final Map<String, List<String>> fieldErrors;
  final DateTime? actionTimestamp;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.isRefreshing = false,
    this.isSavingProfile = false,
    this.isUploadingAvatar = false,
    this.avatarCacheVersion,
    this.actionOrigin = ProfileActionOrigin.none,
    this.actionMessage,
    this.actionError,
    this.mediaErrorCode,
    this.fieldErrors = const {},
    this.actionTimestamp,
  });

  bool get hasProfile => profile != null;

  String? firstFieldError(String field) {
    final target = field.trim().toLowerCase();
    for (final entry in fieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  ProfileState copyWith({
    ProfileStatus? status,
    FieldUpdate<UserProfile?>? profile,
    bool? isRefreshing,
    bool? isSavingProfile,
    bool? isUploadingAvatar,
    FieldUpdate<String?>? avatarCacheVersion,
    ProfileActionOrigin? actionOrigin,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionError,
    FieldUpdate<MediaInputErrorCode?>? mediaErrorCode,
    Map<String, List<String>>? fieldErrors,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile != null ? profile.value : this.profile,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSavingProfile: isSavingProfile ?? this.isSavingProfile,
      isUploadingAvatar: isUploadingAvatar ?? this.isUploadingAvatar,
      avatarCacheVersion: avatarCacheVersion != null
          ? avatarCacheVersion.value
          : this.avatarCacheVersion,
      actionOrigin: actionOrigin ?? this.actionOrigin,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionError: actionError != null ? actionError.value : this.actionError,
      mediaErrorCode: mediaErrorCode != null
          ? mediaErrorCode.value
          : this.mediaErrorCode,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  ProfileState clearedFeedback({ProfileActionOrigin? origin}) {
    return copyWith(
      actionOrigin: origin ?? ProfileActionOrigin.none,
      actionMessage: const FieldUpdate(null),
      actionError: const FieldUpdate(null),
      mediaErrorCode: const FieldUpdate(null),
      fieldErrors: const {},
      actionTimestamp: const FieldUpdate(null),
    );
  }

  @override
  List<Object?> get props => [
    status,
    profile,
    isRefreshing,
    isSavingProfile,
    isUploadingAvatar,
    avatarCacheVersion,
    actionOrigin,
    actionMessage,
    actionError,
    mediaErrorCode,
    fieldErrors,
    actionTimestamp,
  ];
}
