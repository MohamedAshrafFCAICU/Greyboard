import '../../../../core/constants/country_dial_constants.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/i_profile_repository.dart';

/// Wire DTO and local Hive JSON serializer for [UserProfile].
class UserProfileModel {
  static const int schemaVersion = 1;

  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String? phoneNumber;
  final String? country;
  final DateTime? dateOfBirth;
  final String? title;
  final String? pictureUrl;

  const UserProfileModel({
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

  factory UserProfileModel.fromEntity(UserProfile entity) {
    return UserProfileModel(
      userId: entity.userId,
      firstName: entity.firstName,
      lastName: entity.lastName,
      email: entity.email,
      phoneNumber: entity.phoneNumber,
      country: entity.country,
      dateOfBirth: entity.dateOfBirth,
      title: entity.title,
      pictureUrl: entity.pictureUrl,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final rawDob = json['dateOfBirth'] ?? json['DateOfBirth'];
    final parsedDob = _parseDateOnly(rawDob);

    return UserProfileModel(
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      firstName: (json['firstName'] ?? json['FirstName'] ?? '')
          .toString()
          .trim(),
      lastName: (json['lastName'] ?? json['LastName'] ?? '').toString().trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      phoneNumber: _nullableString(json['phoneNumber'] ?? json['PhoneNumber']),
      country: _nullableString(json['country'] ?? json['Country']),
      dateOfBirth: parsedDob,
      title: _nullableString(json['title'] ?? json['Title']),
      pictureUrl: _nullableString(json['pictureUrl'] ?? json['PictureUrl']),
    );
  }

  static UserProfileModel? fromLocalJson(Map<String, dynamic> json) {
    final version = json['_schemaVersion'];
    if (version != schemaVersion) return null;
    final model = UserProfileModel.fromJson(json);
    if (model.userId.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() {
    return <String, dynamic>{
      '_schemaVersion': schemaVersion,
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'country': country,
      'dateOfBirth': dateOfBirth != null
          ? CountryDialConstants.formatIsoDate(dateOfBirth!)
          : null,
      'title': title,
      'pictureUrl': pictureUrl,
    };
  }

  static Map<String, dynamic> toUpdateRequestJson(UpdateProfileParams params) {
    final cleanPhone = params.phoneNumber?.trim();
    final cleanTitle = params.title?.trim();
    return <String, dynamic>{
      'firstName': params.firstName.trim(),
      'lastName': params.lastName.trim(),
      'phoneNumber': (cleanPhone == null || cleanPhone.isEmpty)
          ? null
          : cleanPhone,
      'country': params.country.trim(),
      'dateOfBirth': CountryDialConstants.formatIsoDate(params.dateOfBirth),
      'title': (cleanTitle == null || cleanTitle.isEmpty) ? null : cleanTitle,
    };
  }

  UserProfile toEntity() {
    return UserProfile(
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

  static String? _nullableString(dynamic raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static DateTime? _parseDateOnly(dynamic raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    if (text.isEmpty) return null;
    final datePart = text.contains('T') ? text.split('T').first : text;
    final parsed = DateTime.tryParse(datePart);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
