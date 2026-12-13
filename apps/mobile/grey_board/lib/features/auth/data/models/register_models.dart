import '../../domain/repositories/i_auth_repository.dart';

class RegisterRequestModel {
  final RegisterParams params;

  const RegisterRequestModel(this.params);

  Map<String, dynamic> toJson() {
    final yyyy = params.dateOfBirth.year.toString().padLeft(4, '0');
    final mm = params.dateOfBirth.month.toString().padLeft(2, '0');
    final dd = params.dateOfBirth.day.toString().padLeft(2, '0');
    final trimmedTitle = params.title?.trim();
    final trimmedPhone = params.phoneNumber?.trim();

    return <String, dynamic>{
      'firstName': params.firstName.trim(),
      'lastName': params.lastName.trim(),
      'username': params.username.trim(),
      'email': params.email.trim(),
      'password': params.password,
      'confirmPassword': params.confirmPassword,
      if (trimmedTitle != null && trimmedTitle.isNotEmpty)
        'title': trimmedTitle,
      if (trimmedPhone != null && trimmedPhone.isNotEmpty)
        'phoneNumber': trimmedPhone,
      'dateOfBirth': '$yyyy-$mm-$dd',
      'country': params.country.trim(),
    };
  }
}

class RegisterResponseModel {
  final String userId;
  final String email;
  final String username;
  final String fullName;
  final String message;

  const RegisterResponseModel({
    required this.userId,
    required this.email,
    required this.username,
    required this.fullName,
    required this.message,
  });

  factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
    return RegisterResponseModel(
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      username: (json['username'] ?? json['Username'] ?? '').toString().trim(),
      fullName: (json['fullName'] ?? json['FullName'] ?? '').toString().trim(),
      message: (json['message'] ?? json['Message'] ?? '').toString().trim(),
    );
  }

  RegistrationResult toEntity() {
    return RegistrationResult(
      userId: userId,
      email: email,
      username: username,
      fullName: fullName,
      message: message,
    );
  }
}
