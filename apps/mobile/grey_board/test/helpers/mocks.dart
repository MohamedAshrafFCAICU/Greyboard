import 'package:bloc_test/bloc_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

import 'package:grey_board/core/auth/app_lock_cubit.dart';
import 'package:grey_board/core/auth/app_lock_state.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/network/network_info.dart';
import 'package:grey_board/core/services/biometric_service.dart';
import 'package:grey_board/core/services/i_notification_service.dart';
import 'package:grey_board/core/services/optional/i_fcm_push_service.dart';
import 'package:grey_board/core/services/session_manager.dart';
import 'package:grey_board/core/services/storage_service.dart';

class MockStorageService extends Mock implements StorageService {}

class MockTokenStorage extends Mock implements ITokenStorage {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class MockApiClient extends Mock implements ApiClient {}

class MockDio extends Mock implements Dio {}

class MockNetworkInfo extends Mock implements INetworkInfo {}

class MockBiometricService extends Mock implements IBiometricService {}

class MockNotificationService extends Mock implements INotificationService {}

class MockFcmPushService extends Mock implements IFcmPushService {}

class MockConnectivity extends Mock implements Connectivity {}

class MockSessionManager extends Mock implements SessionManager {}

class MockLocalAuthentication extends Mock implements LocalAuthentication {}

class MockAppLockCubit extends MockCubit<AppLockState>
    implements AppLockCubit {}
