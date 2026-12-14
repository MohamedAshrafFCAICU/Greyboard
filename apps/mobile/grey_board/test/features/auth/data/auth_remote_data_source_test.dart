import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:grey_board/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockApiClient apiClient;
  late _MockDio dio;
  late AuthRemoteDataSourceImpl dataSource;

  final params = RegisterParams(
    firstName: 'Omar',
    lastName: 'Moharram',
    username: 'omar_fcai',
    email: 'omar@fcai.edu.eg',
    password: 'Password1!',
    confirmPassword: 'Password1!',
    dateOfBirth: DateTime(2002, 5, 14),
    country: 'Egypt',
  );

  setUp(() {
    apiClient = _MockApiClient();
    dio = _MockDio();
    when(() => apiClient.dio).thenReturn(dio);
    dataSource = AuthRemoteDataSourceImpl(apiClient: apiClient);
  });

  group('AuthRemoteDataSourceImpl ASP.NET Identity key normalization', () {
    test('normalizes DuplicateUserName, DuplicateEmail, and Password* keys to canonical DTO keys', () async {
      final requestOptions = RequestOptions(path: '/api/auth/register');
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenThrow(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.badResponse,
          response: Response<Map<String, dynamic>>(
            requestOptions: requestOptions,
            statusCode: 400,
            data: {
              'errors': {
                'DuplicateUserName': ['Username already taken.'],
                'InvalidEmail': ['Email format invalid.'],
                'PasswordTooShort': ['At least 8 characters required.'],
                'PasswordRequiresDigit': ['At least 1 digit required.'],
                'ConfirmPassword': ['Passwords do not match.'],
              },
            },
          ),
        ),
      );

      await expectLater(
        () => dataSource.register(params),
        throwsA(
          isA<ServerException>().having(
            (e) => e.validationErrors,
            'validationErrors',
            equals({
              'username': ['Username already taken.'],
              'email': ['Email format invalid.'],
              'password': [
                'At least 8 characters required.',
                'At least 1 digit required.',
              ],
              'ConfirmPassword': ['Passwords do not match.'],
            }),
          ),
        ),
      );
    });

    test('normalizes List-format InvalidUserName and DuplicateEmail errors cleanly', () async {
      final requestOptions = RequestOptions(path: '/api/auth/register');
      when(
        () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
      ).thenThrow(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.badResponse,
          response: Response<Map<String, dynamic>>(
            requestOptions: requestOptions,
            statusCode: 400,
            data: {
              'errors': [
                {'field': 'InvalidUserName', 'message': 'Bad username.'},
                {'field': 'DuplicateEmail', 'message': 'Duplicate email.'},
              ],
            },
          ),
        ),
      );

      await expectLater(
        () => dataSource.register(params),
        throwsA(
          isA<ServerException>().having(
            (e) => e.validationErrors,
            'validationErrors',
            equals({
              'username': ['Bad username.'],
              'email': ['Duplicate email.'],
            }),
          ),
        ),
      );
    });
  });
}
