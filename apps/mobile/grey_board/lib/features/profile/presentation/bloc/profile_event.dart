import 'package:equatable/equatable.dart';

import '../../domain/entities/avatar_upload_input.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/i_profile_repository.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class ProfileLoadRequested extends ProfileEvent {
  final bool forceRefresh;

  const ProfileLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class ProfileUpdateSubmitted extends ProfileEvent {
  final UpdateProfileParams params;

  const ProfileUpdateSubmitted(this.params);

  @override
  List<Object?> get props => [params];
}

class ProfileAvatarUploadRequested extends ProfileEvent {
  final AvatarUploadInput input;

  const ProfileAvatarUploadRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class ProfileAvatarDeleteRequested extends ProfileEvent {
  const ProfileAvatarDeleteRequested();
}

class ProfileUpdatedFromStream extends ProfileEvent {
  final UserProfile profile;

  const ProfileUpdatedFromStream(this.profile);

  @override
  List<Object?> get props => [profile];
}

class ProfileFeedbackCleared extends ProfileEvent {
  const ProfileFeedbackCleared();
}
