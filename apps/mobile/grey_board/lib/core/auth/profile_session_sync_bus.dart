import 'dart:async';

import 'package:equatable/equatable.dart';

/// Domain-level identity payload broadcast from `features/profile` to
/// `features/auth` without importing feature BLoCs or DataSources across
/// feature boundaries.
class ProfileIdentitySyncEvent extends Equatable {
  final String userId;
  final String fullName;
  final String email;
  final String? pictureUrl;

  const ProfileIdentitySyncEvent({
    required this.userId,
    required this.fullName,
    required this.email,
    this.pictureUrl,
  });

  @override
  List<Object?> get props => [userId, fullName, email, pictureUrl];
}

/// Decoupled event bus synchronizing authenticated profile identity updates and
/// cross-route profile refresh signals (e.g., after email-change confirmation).
class ProfileSessionSyncBus {
  final _identityController =
      StreamController<ProfileIdentitySyncEvent>.broadcast();
  final _refreshRequestController = StreamController<void>.broadcast();

  Stream<ProfileIdentitySyncEvent> get stream => _identityController.stream;
  Stream<void> get refreshRequests => _refreshRequestController.stream;

  void publishIdentity(ProfileIdentitySyncEvent event) {
    if (_identityController.isClosed) return;
    _identityController.add(event);
  }

  void requestProfileRefresh() {
    if (_refreshRequestController.isClosed) return;
    _refreshRequestController.add(null);
  }

  void dispose() {
    if (!_identityController.isClosed) {
      _identityController.close();
    }
    if (!_refreshRequestController.isClosed) {
      _refreshRequestController.close();
    }
  }
}
