import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'logger.dart';

/// Lightweight debug-only [BlocObserver] routing BLoC lifecycle transitions
/// and uncaught errors through the payload-safe [AppLogger].
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    if (kDebugMode) {
      AppLogger.log(
        '[BLoC] ${bloc.runtimeType}: '
        '${change.currentState.runtimeType} -> ${change.nextState.runtimeType}',
      );
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    AppLogger.error(
      '[BLoC Error] ${bloc.runtimeType}: ${AppLogger.describeError(error)}',
      kDebugMode ? error : null,
      kDebugMode ? stackTrace : null,
    );
    super.onError(bloc, error, stackTrace);
  }
}
