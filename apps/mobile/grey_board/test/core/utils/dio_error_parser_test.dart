import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/generated/app_localizations_ar.dart';
import 'package:grey_board/core/l10n/generated/app_localizations_en.dart';
import 'package:grey_board/core/utils/dio_error_parser.dart';

DioException _dioError({
  required int statusCode,
  required dynamic data,
  String path = '/api/course/join',
}) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: data,
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  group('DioErrorParser — Dual ASP.NET validation formats & EN/AR l10n', () {
    test('parses ASP.NET Service ValidationException List format', () {
      final err = _dioError(
        statusCode: 400,
        data: {
          'message': 'One or more validation errors occurred.',
          'errors': [
            {
              'field': 'Email',
              'message': 'Email is already registered.',
              'attemptedValue': 'a@b.com',
            },
            {'field': 'Password', 'message': 'Password must contain a digit.'},
          ],
          'stackTrace': 'at FCAI.Greyboard.API...',
        },
      );

      final parsed = DioErrorParser.parse(err, l10n: en);
      expect(parsed.fieldErrors['Email'], ['Email is already registered.']);
      expect(parsed.fieldErrors['Password'], [
        'Password must contain a digit.',
      ]);
      expect(parsed.firstFieldError('email'), 'Email is already registered.');
      expect(parsed.message, contains('Email is already registered.'));
      expect(parsed.message, isNot(contains('stackTrace')));
    });

    test('parses ASP.NET MVC/FluentValidation Map format', () {
      final err = _dioError(
        statusCode: 400,
        data: {
          'title': 'One or more validation errors occurred.',
          'errors': {
            'Email': ['Email is required.', 'Invalid email format.'],
            'Title': ['Title is too short.'],
          },
          'details': 'System.Exception: internal',
        },
      );

      final parsed = DioErrorParser.parse(err, l10n: en);
      expect(parsed.fieldErrors['Email'], [
        'Email is required.',
        'Invalid email format.',
      ]);
      expect(parsed.fieldErrors['Title'], ['Title is too short.']);
      expect(parsed.message, contains('Email is required.'));
      expect(parsed.message, isNot(contains('System.Exception')));
    });

    test('suppresses global toasts for 401, 403, 404, and 422 containing student id', () {
      expect(
        DioErrorParser.shouldSuppressGlobalToast(
          _dioError(statusCode: 401, data: {'message': 'Unauthorized'}),
        ),
        isTrue,
      );
      expect(
        DioErrorParser.shouldSuppressGlobalToast(
          _dioError(statusCode: 403, data: {'message': 'Forbidden'}),
        ),
        isTrue,
      );
      expect(
        DioErrorParser.shouldSuppressGlobalToast(
          _dioError(statusCode: 404, data: {'message': 'Not Found'}),
        ),
        isTrue,
      );
      expect(
        DioErrorParser.shouldSuppressGlobalToast(
          _dioError(
            statusCode: 422,
            data: {
              'message': 'Please complete your Student ID before joining.',
            },
          ),
        ),
        isTrue,
      );
      expect(
        DioErrorParser.shouldSuppressGlobalToast(
          _dioError(statusCode: 422, data: {'message': 'Already enrolled.'}),
        ),
        isFalse,
      );
    });

    test('localizes HTTP status fallbacks and machine codes in EN and AR', () {
      final notFound = _dioError(
        statusCode: 404,
        data: {'message': 'Not Found.'},
      );
      expect(DioErrorParser.parseMessage(notFound, l10n: en), en.notFoundError);
      expect(DioErrorParser.parseMessage(notFound, l10n: ar), ar.notFoundError);

      final locked = _dioError(
        statusCode: 401,
        data: {'code': 'ACCOUNT_LOCKED', 'message': 'Unauthorized.'},
      );
      expect(
        DioErrorParser.parseMessage(locked, l10n: ar),
        ar.accountLockedError,
      );

      final invalidLogin = _dioError(
        statusCode: 401,
        path: '/api/auth/login',
        data: {'message': 'Invalid username or password.'},
      );
      expect(
        DioErrorParser.parseMessage(invalidLogin, l10n: en),
        en.invalidCredentialsError,
      );
      expect(
        DioErrorParser.parseMessage(invalidLogin, l10n: ar),
        ar.invalidCredentialsError,
      );
    });

    test('extracts integer Retry-After header seconds on 429 rate limits', () {
      final response = Response<dynamic>(
        requestOptions: RequestOptions(
          path: '/api/auth/resend-confirmation-email',
        ),
        statusCode: 429,
        headers: Headers.fromMap({
          'retry-after': ['42'],
        }),
        data: {
          'statusCode': 429,
          'success': false,
          'message': 'Please wait 42 seconds before requesting another email.',
        },
      );
      final err = DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
      );

      final parsed = DioErrorParser.parse(err);
      expect(parsed.statusCode, 429);
      expect(parsed.retryAfterSeconds, 42);
      expect(parsed.message, contains('42 seconds'));
    });
  });
}
