import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';

/// Pure-Dart domain entity representing the authenticated user's profile.
class UserProfile extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? country;
  final DateTime? dateOfBirth;
  final String? title;
  final String? pictureUrl;

  const UserProfile({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phoneNumber,
    this.country,
    this.dateOfBirth,
    this.title,
    this.pictureUrl,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final f = firstName.trim();
    final l = lastName.trim();
    if (f.isEmpty && l.isEmpty) return '';
    final firstInitial = f.isNotEmpty ? String.fromCharCode(f.runes.first) : '';
    final lastInitial = l.isNotEmpty ? String.fromCharCode(l.runes.first) : '';
    return '$firstInitial$lastInitial'.toUpperCase();
  }

  UserProfile copyWith({
    String? userId,
    String? firstName,
    String? lastName,
    String? email,
    FieldUpdate<String?>? phoneNumber,
    FieldUpdate<String?>? country,
    FieldUpdate<DateTime?>? dateOfBirth,
    FieldUpdate<String?>? title,
    FieldUpdate<String?>? pictureUrl,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      phoneNumber: phoneNumber != null ? phoneNumber.value : this.phoneNumber,
      country: country != null ? country.value : this.country,
      dateOfBirth: dateOfBirth != null ? dateOfBirth.value : this.dateOfBirth,
      title: title != null ? title.value : this.title,
      pictureUrl: pictureUrl != null ? pictureUrl.value : this.pictureUrl,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    firstName,
    lastName,
    email,
    phoneNumber,
    country,
    dateOfBirth,
    title,
    pictureUrl,
  ];
}
