import '../../domain/repositories/i_auth_repository.dart';

class CompleteProfileRequestModel {
  final CompleteProfileParams params;

  const CompleteProfileRequestModel(this.params);

  Map<String, dynamic> toJson() {
    final yyyy = params.dateOfBirth.year.toString().padLeft(4, '0');
    final mm = params.dateOfBirth.month.toString().padLeft(2, '0');
    final dd = params.dateOfBirth.day.toString().padLeft(2, '0');

    return <String, dynamic>{
      'username': params.username.trim(),
      'password': params.password,
      'confirmPassword': params.confirmPassword,
      'dateOfBirth': '$yyyy-$mm-$dd',
      'country': params.country.trim(),
    };
  }
}
