import '../../domain/entities/user_profile_summary.dart';

class UserProfileSummaryModel {
  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? country;
  final DateTime? dateOfBirth;
  final String? title;
  final String? pictureUrl;

  const UserProfileSummaryModel({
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

  factory UserProfileSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawDob = json['dateOfBirth'] ?? json['DateOfBirth'];
    final dob = rawDob != null && rawDob.toString().trim().isNotEmpty
        ? DateTime.tryParse(rawDob.toString().trim())
        : null;

    return UserProfileSummaryModel(
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      firstName: (json['firstName'] ?? json['FirstName'] ?? '')
          .toString()
          .trim(),
      lastName: (json['lastName'] ?? json['LastName'] ?? '').toString().trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      phoneNumber: _nullableString(json['phoneNumber'] ?? json['PhoneNumber']),
      country: _nullableString(json['country'] ?? json['Country']),
      dateOfBirth: dob,
      title: _nullableString(json['title'] ?? json['Title']),
      pictureUrl: _nullableString(json['pictureUrl'] ?? json['PictureUrl']),
    );
  }

  static String? _nullableString(dynamic raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  UserProfileSummary toEntity() {
    return UserProfileSummary(
      userId: userId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phoneNumber,
      country: country,
      dateOfBirth: dateOfBirth,
      title: title,
      pictureUrl: pictureUrl,
    );
  }
}
