import 'package:equatable/equatable.dart';

/// Minimal profile entity used by Feature 1 (`CompleteProfile` DOB guard and
/// shell header summary). Full profile editing belongs to Feature 2.
class UserProfileSummary extends Equatable {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? country;
  final DateTime? dateOfBirth;
  final String? title;
  final String? pictureUrl;

  const UserProfileSummary({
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
