import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../constants/api_constants.dart';
import '../../constants/storage_keys.dart';
import '../../utils/logger.dart';

/// Injectable configuration for [RemoteEndpointService] so each app can supply
/// its own bootstrap manifest URL, fallback production URL, API key, and local
/// dev URLs without hardcoding app-specific values inside `core/`.
class RemoteEndpointConfig {
  final String defaultProductionBaseUrl;
  final String? bootstrapConfigUrl;
  final String? defaultApiKey;
  final String? localBaseUrl;
  final String healthEndpointPath;
  final Duration bootstrapTimeout;
  final Duration localProbeTimeout;

  const RemoteEndpointConfig({
    this.defaultProductionBaseUrl = ApiConstants.defaultProductionBaseUrl,
    this.bootstrapConfigUrl,
    this.defaultApiKey,
    this.localBaseUrl,
    this.healthEndpointPath = ApiConstants.healthEndpointPath,
    this.bootstrapTimeout = ApiConstants.bootstrapTimeout,
    this.localProbeTimeout = ApiConstants.localProbeTimeout,
  });
}

/// Zero-Rebuild Remote Endpoint Service:
/// Manages active API endpoint discovery, persistent secure caching,
/// and live synchronization with Dio options.
class RemoteEndpointService {
  final FlutterSecureStorage secureStorage;
  final RemoteEndpointConfig config;
  final Dio? clientDio;
  final Dio? localProbeDio;
  final Connectivity? connectivity;
  final bool enableLocalProbe;

  Dio? _boundDio;
  late String _activeBaseUrl;
  String? _activeApiKey;
  late String _persistedProductionBaseUrl;
  String? _persistedProductionApiKey;
  bool _isUsingLocalOverride = false;
  int _cachedVersion = 0;
  List<String> _fallbackBaseUrls = [];

  Future<bool>? _inFlightRefresh;
  Future<void>? _initialProbeFuture;

  RemoteEndpointService({
    required this.secureStorage,
    this.config = const RemoteEndpointConfig(),
    this.clientDio,
    this.localProbeDio,
    this.connectivity,
    bool? enableLocalProbe,
  }) : enableLocalProbe =
           enableLocalProbe ??
           (!kReleaseMode && (clientDio == null || localProbeDio != null)) {
    final defaultUrl =
        !kReleaseMode &&
            config.bootstrapConfigUrl == null &&
            config.defaultProductionBaseUrl ==
                ApiConstants.defaultProductionBaseUrl
        ? ApiConstants.baseUrl
        : config.defaultProductionBaseUrl;
    _activeBaseUrl = ApiConstants.normalizeBaseUrl(defaultUrl);
    _persistedProductionBaseUrl = _activeBaseUrl;
    _isUsingLocalOverride =
        !kReleaseMode && ApiConstants.isLocalUrl(_activeBaseUrl);
  }

  /// Returns the current active base URL in memory (0ms synchronous access).
  String get activeBaseUrl => _activeBaseUrl;

  /// Returns the optional active API key (e.g. X-Api-Key) in memory.
  String? get activeApiKey => _activeApiKey;

  /// Returns true when the service is currently wired to a local dev server.
  bool get isUsingLocalOverride => _isUsingLocalOverride;

  /// Returns the current configuration version.
  int get activeVersion => _cachedVersion;

  /// Returns an unmodifiable list of fallback base URLs.
  List<String> get fallbackBaseUrls => List.unmodifiable(_fallbackBaseUrls);

  /// Binds the application's primary Dio instance and applies active base URL and headers.
  void bindDio(Dio dio) {
    _boundDio = dio;
    _applyToDio(dio);
  }

  void _applyToDio(Dio dio) {
    dio.options.baseUrl = _activeBaseUrl;
    if (_activeApiKey != null && _activeApiKey!.trim().isNotEmpty) {
      dio.options.headers[ApiConstants.apiKeyHeader] = _activeApiKey!.trim();
    } else {
      dio.options.headers.remove(ApiConstants.apiKeyHeader);
    }
  }

  /// Initializes the service during app boot.
  /// Reads from secure storage or falls back to [RemoteEndpointConfig.defaultProductionBaseUrl].
  /// In non-release builds, probes a running local dev server so local testing
  /// works automatically without toggling `.env` or API keys.
  /// Set [awaitLocalProbe] to `false` during app startup so local probing runs
  /// in the background without holding the native splash screen.
  Future<void> init({bool awaitLocalProbe = true}) async {
    _isUsingLocalOverride = false;

    try {
      final reads = await Future.wait<String?>([
        secureStorage.read(key: StorageKeys.remoteEndpointBaseUrlKey),
        secureStorage.read(key: StorageKeys.remoteEndpointApiKeyKey),
        secureStorage.read(key: StorageKeys.remoteEndpointConfigVersionKey),
        secureStorage.read(key: StorageKeys.remoteEndpointFallbackUrlsKey),
      ]);
      final savedUrl = reads[0];
      final savedKey = reads[1];
      final savedVer = reads[2];
      final savedFallbacks = reads[3];

      if (savedUrl != null &&
          savedUrl.trim().isNotEmpty &&
          !ApiConstants.isLocalUrl(savedUrl)) {
        _persistedProductionBaseUrl = ApiConstants.normalizeBaseUrl(savedUrl);
      } else if (!kReleaseMode &&
          config.bootstrapConfigUrl == null &&
          config.defaultProductionBaseUrl ==
              ApiConstants.defaultProductionBaseUrl) {
        _persistedProductionBaseUrl = ApiConstants.normalizeBaseUrl(
          ApiConstants.baseUrl,
        );
      } else {
        _persistedProductionBaseUrl = ApiConstants.normalizeBaseUrl(
          config.defaultProductionBaseUrl,
        );
      }

      if (!kReleaseMode && ApiConstants.hasConfiguredBaseUrl) {
        _persistedProductionBaseUrl = ApiConstants.normalizeBaseUrl(
          ApiConstants.baseUrl,
        );
      }

      final envApiKey = config.defaultApiKey ?? ApiConstants.apiKey;
      final trimmedEnvKey = envApiKey?.trim();
      final resolvedKey = (savedKey != null && savedKey.trim().isNotEmpty)
          ? savedKey.trim()
          : (trimmedEnvKey != null && trimmedEnvKey.isNotEmpty
                ? trimmedEnvKey
                : null);
      _persistedProductionApiKey =
          ApiConstants.isLocalUrl(_persistedProductionBaseUrl)
          ? null
          : resolvedKey;

      _activeBaseUrl = _persistedProductionBaseUrl;
      _activeApiKey = _persistedProductionApiKey;
      _isUsingLocalOverride =
          !kReleaseMode && ApiConstants.isLocalUrl(_activeBaseUrl);
      _cachedVersion = savedVer != null ? (int.tryParse(savedVer) ?? 0) : 0;

      if (savedFallbacks != null && savedFallbacks.trim().isNotEmpty) {
        try {
          final decoded = json.decode(savedFallbacks);
          if (decoded is List) {
            _fallbackBaseUrls = decoded
                .map((e) => ApiConstants.normalizeBaseUrl(e.toString()))
                .where((e) => e.startsWith('https://'))
                .toList();
          }
        } catch (_) {}
      }
    } catch (e) {
      AppLogger.warning('RemoteEndpointService init storage read warning: $e');
      final fallbackBase = (!kReleaseMode && ApiConstants.hasConfiguredBaseUrl)
          ? ApiConstants.baseUrl
          : config.defaultProductionBaseUrl;
      _persistedProductionBaseUrl = ApiConstants.normalizeBaseUrl(fallbackBase);
      final fallbackKey = (config.defaultApiKey ?? ApiConstants.apiKey)?.trim();
      _persistedProductionApiKey =
          ApiConstants.isLocalUrl(_persistedProductionBaseUrl)
          ? null
          : (fallbackKey != null && fallbackKey.isNotEmpty
                ? fallbackKey
                : null);
      _activeBaseUrl = _persistedProductionBaseUrl;
      _activeApiKey = _persistedProductionApiKey;
    }

    if (_boundDio != null) {
      _applyToDio(_boundDio!);
    }

    // Gated by `!kReleaseMode` (`enableLocalProbe`) so production/release builds
    // never probe localhost/emulator ports or bypass HTTPS + X-Api-Key.
    if (enableLocalProbe) {
      late final Future<void> probeFuture;
      probeFuture = _probeAndApplyLocalEndpoint().then((_) {}).whenComplete(() {
        if (identical(_initialProbeFuture, probeFuture)) {
          _initialProbeFuture = null;
        }
      });
      _initialProbeFuture = probeFuture;
      if (awaitLocalProbe) {
        await probeFuture;
      } else {
        unawaited(probeFuture);
      }
    } else {
      _initialProbeFuture = null;
    }
  }

  /// In non-release builds with local probing enabled, awaits the in-flight
  /// initial local-backend health probe (bounded by [ApiConstants.localProbeTimeout])
  /// so outgoing requests never hit production with a local token during Hot Restart.
  /// Immediately returns in release builds (`enableLocalProbe == false`).
  Future<void> ensureInitialProbeSettled() async {
    if (!enableLocalProbe) return;
    final pending = _initialProbeFuture;
    if (pending == null) return;
    try {
      await pending;
    } catch (_) {}
  }

  List<String> _buildLocalProbeCandidates() {
    final candidates = <String>[];
    void addCandidate(String? raw) {
      if (raw == null || raw.trim().isEmpty) return;
      final norm = ApiConstants.normalizeBaseUrl(raw);
      if (!candidates.contains(norm)) {
        candidates.add(norm);
      }
    }

    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final configuredLocalUrl = config.localBaseUrl ?? ApiConstants.localBaseUrl;
    final hasExplicitRemoteConfig =
        !kReleaseMode &&
        ApiConstants.hasConfiguredBaseUrl &&
        !ApiConstants.isLocalUrl(ApiConstants.baseUrl) &&
        configuredLocalUrl == null;
    if (hasExplicitRemoteConfig) {
      // Honor explicit non-local API_BASE_URL (e.g. .env) instead of hijacking to 10.0.2.2:5112.
      return const <String>[];
    }
    if (!kReleaseMode && ApiConstants.hasConfiguredBaseUrl) {
      addCandidate(ApiConstants.baseUrl);
    }
    if (isAndroid) {
      // On Android emulator, 10.0.2.2 reaches host localhost; localhost works via `adb reverse`.
      addCandidate(configuredLocalUrl);
      addCandidate(ApiConstants.localAndroidEmulatorBaseUrl);
      addCandidate(ApiConstants.localDesktopBaseUrl);
    } else {
      addCandidate(configuredLocalUrl);
      addCandidate(ApiConstants.localDesktopBaseUrl);
      addCandidate(ApiConstants.localLoopbackBaseUrl);
    }

    return candidates;
  }

  Future<bool> _probeAndApplyLocalEndpoint() async {
    final candidates = _buildLocalProbeCandidates();
    if (candidates.isEmpty) return false;

    final probeDio =
        localProbeDio ??
        Dio(
          BaseOptions(
            connectTimeout: config.localProbeTimeout,
            receiveTimeout: config.localProbeTimeout,
            sendTimeout: config.localProbeTimeout,
          ),
        );

    final results = await Future.wait<bool>(
      candidates.map((base) async {
        try {
          final response = await probeDio.get<dynamic>(
            '$base${config.healthEndpointPath}',
          );
          return response.statusCode == 200;
        } catch (_) {
          return false;
        }
      }),
    );

    for (var i = 0; i < candidates.length; i++) {
      if (results[i]) {
        final previousBaseUrl = _activeBaseUrl;
        final previousApiKey = _activeApiKey;
        _isUsingLocalOverride = true;
        _activeBaseUrl = candidates[i];
        // Never send the production server API key to a local dev server,
        // while keeping the persisted key untouched in secure storage.
        _activeApiKey = null;
        if (_boundDio != null &&
            (_activeBaseUrl != previousBaseUrl ||
                _activeApiKey != previousApiKey)) {
          _applyToDio(_boundDio!);
        }
        AppLogger.log(
          'RemoteEndpointService: Wired to local backend at $_activeBaseUrl',
        );
        return true;
      }
    }

    return false;
  }

  Future<bool> _isOffline() async {
    if (connectivity == null) return false;
    try {
      final results = await connectivity!.checkConnectivity();
      return results.isEmpty ||
          results.every((r) => r == ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isEndpointReachable(String baseUrl) async {
    final normalized = ApiConstants.normalizeBaseUrl(baseUrl);
    if (normalized.isEmpty) return false;

    final probeDio =
        localProbeDio ??
        Dio(
          BaseOptions(
            connectTimeout: config.bootstrapTimeout,
            receiveTimeout: config.bootstrapTimeout,
            sendTimeout: config.bootstrapTimeout,
          ),
        );

    try {
      final response = await probeDio.get<dynamic>(
        '$normalized${config.healthEndpointPath}',
      );
      final code = response.statusCode;
      return code != null && code < 500;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      return code != null && code < 500;
    } catch (_) {
      return false;
    }
  }

  /// Re-probes local dev endpoints in non-release builds (e.g. on Offline -> Online
  /// connectivity recovery) so queued mutations target the local backend instead of
  /// staying stuck on a fallback production URL.
  Future<bool> recoverLocalEndpointIfAvailable() async {
    if (!enableLocalProbe) return false;
    if (await _isOffline()) return false;

    if (_isUsingLocalOverride) {
      if (_boundDio != null && _boundDio!.options.baseUrl != _activeBaseUrl) {
        _applyToDio(_boundDio!);
      }
      return true;
    }

    return _probeAndApplyLocalEndpoint();
  }

  /// Silently fetches the signed JSON bootstrap manifest from ApiConstants.bootstrapConfigUrl.
  /// Enforces HTTPS, 3s timeout, and validates payload integrity.
  /// Returns `true` if activeBaseUrl or apiKey changed, `false` otherwise.
  Future<bool> refreshConfig({bool force = false}) {
    if (_isUsingLocalOverride && !force) {
      return Future.value(false);
    }

    if (_inFlightRefresh != null) {
      return _inFlightRefresh!;
    }

    final completer = Completer<bool>();
    _inFlightRefresh = completer.future;

    _executeRefresh(force: force)
        .then((result) {
          completer.complete(result);
        })
        .catchError((dynamic error) {
          completer.complete(false);
        })
        .whenComplete(() {
          _inFlightRefresh = null;
        });

    return completer.future;
  }

  Future<bool> _executeRefresh({bool force = false}) async {
    if (await _isOffline()) {
      return false;
    }

    if (!force) {
      await ensureInitialProbeSettled();
      if (_isUsingLocalOverride) {
        return false;
      }
    }

    final wasUsingLocalOverride = _isUsingLocalOverride;
    final previousLocalUrl = _activeBaseUrl;

    if (wasUsingLocalOverride && force && enableLocalProbe) {
      final localReachable = await _probeAndApplyLocalEndpoint();
      if (localReachable) {
        return _activeBaseUrl != previousLocalUrl;
      }
    }

    final bootstrapUrl = config.bootstrapConfigUrl?.trim();
    if (bootstrapUrl == null || bootstrapUrl.isEmpty) {
      return await _fallbackFromStoppedLocalIfReachable(
        wasUsingLocalOverride: wasUsingLocalOverride,
        previousLocalUrl: previousLocalUrl,
      );
    }

    try {
      final fetchDio =
          clientDio ??
          Dio(
            BaseOptions(
              connectTimeout: config.bootstrapTimeout,
              receiveTimeout: config.bootstrapTimeout,
              sendTimeout: config.bootstrapTimeout,
            ),
          );

      final response = await fetchDio.get<dynamic>(bootstrapUrl);
      if (response.statusCode != 200 || response.data == null) {
        return await _fallbackFromStoppedLocalIfReachable(
          wasUsingLocalOverride: wasUsingLocalOverride,
          previousLocalUrl: previousLocalUrl,
        );
      }

      final Map<String, dynamic> data;
      if (response.data is Map<String, dynamic>) {
        data = response.data as Map<String, dynamic>;
      } else if (response.data is String) {
        final decoded = json.decode(response.data as String);
        if (decoded is! Map<String, dynamic>) {
          return await _fallbackFromStoppedLocalIfReachable(
            wasUsingLocalOverride: wasUsingLocalOverride,
            previousLocalUrl: previousLocalUrl,
          );
        }
        data = decoded;
      } else if (response.data is Map) {
        data = Map<String, dynamic>.from(response.data as Map);
      } else {
        return await _fallbackFromStoppedLocalIfReachable(
          wasUsingLocalOverride: wasUsingLocalOverride,
          previousLocalUrl: previousLocalUrl,
        );
      }

      final rawBaseUrl = data['apiBaseUrl'];
      if (rawBaseUrl is! String || rawBaseUrl.trim().isEmpty) {
        return await _fallbackFromStoppedLocalIfReachable(
          wasUsingLocalOverride: wasUsingLocalOverride,
          previousLocalUrl: previousLocalUrl,
        );
      }

      final normalizedUrl = ApiConstants.normalizeBaseUrl(rawBaseUrl);
      // STRICT HTTPS ENFORCEMENT
      if (!normalizedUrl.startsWith('https://')) {
        AppLogger.warning(
          'RemoteEndpointService: Rejected insecure non-HTTPS endpoint: $normalizedUrl',
        );
        return await _fallbackFromStoppedLocalIfReachable(
          wasUsingLocalOverride: wasUsingLocalOverride,
          previousLocalUrl: previousLocalUrl,
        );
      }

      final version = data['version'] is int
          ? data['version'] as int
          : int.tryParse(data['version']?.toString() ?? '') ?? 0;
      if (!force && version < _cachedVersion) {
        return false;
      }

      final newApiKey =
          data['apiKey'] is String &&
              (data['apiKey'] as String).trim().isNotEmpty
          ? (data['apiKey'] as String).trim()
          : null;

      final List<String> newFallbacks = [];
      if (data['fallbackBaseUrls'] is List) {
        for (final item in data['fallbackBaseUrls'] as List) {
          final s = item?.toString();
          if (s != null && s.trim().isNotEmpty) {
            final norm = ApiConstants.normalizeBaseUrl(s);
            if (norm.startsWith('https://')) {
              newFallbacks.add(norm);
            }
          }
        }
      }

      final urlChanged = normalizedUrl != _activeBaseUrl;
      final keyChanged = newApiKey != _activeApiKey;
      final versionChanged = version != _cachedVersion;
      final fallbacksChanged = !listEquals(newFallbacks, _fallbackBaseUrls);

      if (!force && _isUsingLocalOverride) {
        return false;
      }

      if (urlChanged ||
          keyChanged ||
          versionChanged ||
          fallbacksChanged ||
          force) {
        _isUsingLocalOverride = false;
        _persistedProductionBaseUrl = normalizedUrl;
        _persistedProductionApiKey = newApiKey;
        _activeBaseUrl = normalizedUrl;
        _activeApiKey = newApiKey;
        _cachedVersion = version;
        _fallbackBaseUrls = newFallbacks;

        try {
          await secureStorage.write(
            key: StorageKeys.remoteEndpointBaseUrlKey,
            value: normalizedUrl,
          );
          if (newApiKey != null) {
            await secureStorage.write(
              key: StorageKeys.remoteEndpointApiKeyKey,
              value: newApiKey,
            );
          } else {
            await secureStorage.delete(
              key: StorageKeys.remoteEndpointApiKeyKey,
            );
          }
          await secureStorage.write(
            key: StorageKeys.remoteEndpointConfigVersionKey,
            value: version.toString(),
          );
          await secureStorage.write(
            key: StorageKeys.remoteEndpointFallbackUrlsKey,
            value: json.encode(newFallbacks),
          );
        } catch (e) {
          AppLogger.warning(
            'Failed to persist remote endpoint to secure storage: $e',
          );
        }

        if (_boundDio != null) {
          _applyToDio(_boundDio!);
        }

        return urlChanged || keyChanged;
      }

      return false;
    } catch (e) {
      AppLogger.warning(
        'RemoteEndpointService bootstrap fetch failed silently: $e',
      );
      return await _fallbackFromStoppedLocalIfReachable(
        wasUsingLocalOverride: wasUsingLocalOverride,
        previousLocalUrl: previousLocalUrl,
      );
    }
  }

  /// Only switches from a local dev override to [_persistedProductionBaseUrl]
  /// if the production endpoint is actually reachable. When offline (or when the
  /// production host is unreachable), preserves the local dev override so the app
  /// does not get stuck on a dead production URL.
  Future<bool> _fallbackFromStoppedLocalIfReachable({
    required bool wasUsingLocalOverride,
    required String previousLocalUrl,
  }) async {
    if (!wasUsingLocalOverride) return false;
    if (await _isOffline()) return false;

    final prodReachable = await _isEndpointReachable(
      _persistedProductionBaseUrl,
    );
    if (!prodReachable) {
      return false;
    }

    _isUsingLocalOverride = false;
    _activeBaseUrl = _persistedProductionBaseUrl;
    _activeApiKey = _persistedProductionApiKey;
    if (_boundDio != null) {
      _applyToDio(_boundDio!);
    }
    return _activeBaseUrl != previousLocalUrl;
  }

  /// Promotes the next available fallback URL if the primary server died
  /// and the manifest still lists the failed host as primary.
  Future<bool> promoteFallbackUrl({required String failedUrl}) async {
    final normalizedFailed = ApiConstants.normalizeBaseUrl(failedUrl);
    // Never promote a production fallback URL while preserving a local dev override
    // or while the device itself has no network connectivity.
    if (_isUsingLocalOverride || ApiConstants.isLocalUrl(normalizedFailed)) {
      return false;
    }
    if (await _isOffline()) {
      return false;
    }

    final candidate =
        _fallbackBaseUrls.firstWhereOrNull(
          (url) => url != normalizedFailed && url.startsWith('https://'),
        ) ??
        '';

    if (candidate.isEmpty) {
      return false;
    }

    _activeBaseUrl = candidate;
    if (_boundDio != null) {
      _applyToDio(_boundDio!);
    }

    try {
      await secureStorage.write(
        key: StorageKeys.remoteEndpointBaseUrlKey,
        value: candidate,
      );
    } catch (e) {
      AppLogger.warning('Failed to persist promoted fallback URL: $e');
    }

    return true;
  }
}
