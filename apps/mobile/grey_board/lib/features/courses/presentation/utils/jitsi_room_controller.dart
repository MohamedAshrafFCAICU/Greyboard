import 'dart:convert';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../../../core/utils/logger.dart';
import '../../domain/entities/course_live_session.dart';

/// Testable abstraction over the embedded Jitsi Meet room surface so BLoC &
/// widget tests run cleanly without real WebView/WebRTC hardware.
abstract class IJitsiRoomController {
  Future<void> loadRoom(
    JoinLiveSessionInfo info, {
    required VoidCallback onReadyToClose,
    required ValueChanged<String> onError,
  });

  Future<void> toggleFilmStrip();

  Future<void> toggleTileView();

  Widget buildView(BuildContext context);

  Future<void> dispose();
}

/// `webview_flutter` implementation hosting `external_api.js` inside our own
/// Activity/ViewController so Android `FLAG_SECURE`, iOS capture monitoring,
/// and Flutter floating watermarks remain active above the meeting video.
class WebViewJitsiRoomController implements IJitsiRoomController {
  WebViewController? _controller;
  bool _disposed = false;

  static String sanitizeAndroidUserAgent(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';
    }
    return raw
        .replaceAll(RegExp(r';\s*wv\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  static String _redactJwtTokens(String raw) {
    return raw
        .replaceAll(
          RegExp(r'jwt=[^&\s"]+', caseSensitive: false),
          'jwt=REDACTED',
        )
        .replaceAll(
          RegExp(r'"jwt"\s*:\s*"[^"]+"', caseSensitive: false),
          '"jwt":"REDACTED"',
        )
        .replaceAll(
          RegExp(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b'),
          'REDACTED_JWT',
        );
  }

  @visibleForTesting
  static String buildJitsiHtml(JoinLiveSessionInfo info) {
    final domain = info.jitsiDomain.trim().isEmpty
        ? 'meet.jit.si'
        : info.jitsiDomain.trim();
    final toolbar = info.isModerator
        ? const <String>[
            'microphone',
            'camera',
            'chat',
            'raisehand',
            'participants-pane',
            'filmstrip',
            'tileview',
            'fullscreen',
            'recording',
            'mute-everyone',
            'security',
            'settings',
            'hangup',
            'reactions',
          ]
        : const <String>[
            'microphone',
            'camera',
            'chat',
            'raisehand',
            'participants-pane',
            'filmstrip',
            'tileview',
            'fullscreen',
            'hangup',
            'reactions',
          ];

    final optionsMap = <String, dynamic>{
      'roomName': info.roomName,
      'width': '100%',
      'height': '100%',
      'userInfo': <String, dynamic>{
        'displayName': info.displayName,
        'email': info.email,
      },
      'configOverwrite': <String, dynamic>{
        'startAudioOnly': false,
        'prejoinPageEnabled': false,
        'disableDeepLinking': true,
        'disableThirdPartyRequests': true,
        'hideConferenceSubject': true,
        'subject': info.title,
        'conferenceInfo': const <String, Object>{
          'alwaysVisible': <String>[],
          'autoHide': <String>[],
        },
        'videoQuality': const <String, Object>{
          'codecPreferenceOrder': <String>['VP8', 'H264'],
          'disabledCodec': 'AV1',
        },
        'p2p': const <String, Object>{'enabled': false},
        'fileRecordingsEnabled': info.isModerator || info.allowStudentRecording,
        'liveStreamingEnabled': info.isModerator,
        'localRecording': <String, dynamic>{
          'disable': !(info.isModerator || info.allowStudentRecording),
        },
        'toolbarButtons': toolbar,
      },
      'interfaceConfigOverwrite': const <String, dynamic>{
        'SHOW_JITSI_WATERMARK': false,
        'SHOW_WATERMARK_FOR_GUESTS': false,
        'DISABLE_JOIN_LEAVE_NOTIFICATIONS': false,
      },
      if (info.jwt != null && info.jwt!.trim().isNotEmpty) 'jwt': info.jwt,
    };

    final domainJson = jsonEncode(domain);
    final optionsJson = jsonEncode(optionsMap);
    final scriptSrc = 'https://$domain/external_api.js';

    return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <style>
    html, body, #jitsi-root {
      margin: 0;
      padding: 0;
      width: 100vw;
      height: 100vh;
      overflow: hidden;
      background: #09090B;
    }
    iframe {
      border: 0;
      width: 100%;
      height: 100%;
      display: block;
    }
  </style>
</head>
<body>
  <div id="jitsi-root"></div>
  <script>
    function postToFlutter(msg) {
      try {
        if (window.GreyboardJitsi && typeof window.GreyboardJitsi.postMessage === 'function') {
          window.GreyboardJitsi.postMessage(msg);
        }
      } catch (_) {}
    }
    function initGreyboardJitsi() {
      if (!window.JitsiMeetExternalAPI) {
        postToFlutter('scriptError:JitsiMeetExternalAPI unavailable');
        return;
      }
      try {
        var root = document.getElementById('jitsi-root');
        if (root && typeof MutationObserver === 'function') {
          var observer = new MutationObserver(function(mutations) {
            for (var i = 0; i < mutations.length; i++) {
              var added = mutations[i].addedNodes;
              for (var j = 0; j < added.length; j++) {
                var node = added[j];
                if (node && node.tagName === 'IFRAME') {
                  node.allow = 'camera; microphone; fullscreen; display-capture; autoplay; clipboard-write';
                  observer.disconnect();
                  return;
                }
              }
            }
          });
          observer.observe(root, { childList: true });
        }
        var options = $optionsJson;
        options.parentNode = root;
        var api = new window.JitsiMeetExternalAPI($domainJson, options);
        window._jitsiApi = api;
        api.addEventListener('readyToClose', function() {
          postToFlutter('readyToClose');
        });
      } catch (err) {
        postToFlutter('scriptError:' + (err && err.message ? err.message : 'init failed'));
      }
    }
  </script>
  <script src="$scriptSrc" async onload="initGreyboardJitsi()" onerror="postToFlutter('scriptError:Failed to load Jitsi script')"></script>
</body>
</html>''';
  }

  @override
  Future<void> loadRoom(
    JoinLiveSessionInfo info, {
    required VoidCallback onReadyToClose,
    required ValueChanged<String> onError,
  }) async {
    if (_disposed) return;

    final PlatformWebViewControllerCreationParams params =
        WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();

    final controller = WebViewController.fromPlatformCreationParams(
      params,
      onPermissionRequest: (request) => request.grant(),
    );

    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setBackgroundColor(const Color(0xFF09090B));
    await controller.addJavaScriptChannel(
      'GreyboardJitsi',
      onMessageReceived: (message) {
        if (_disposed) return;
        final text = message.message.trim();
        if (text == 'readyToClose') {
          onReadyToClose();
        } else if (text.startsWith('scriptError:')) {
          onError(text.substring('scriptError:'.length).trim());
        }
      },
    );

    if (controller.platform is AndroidWebViewController) {
      final androidCtrl = controller.platform as AndroidWebViewController;
      await androidCtrl.setMediaPlaybackRequiresUserGesture(false);
      await androidCtrl.setMixedContentMode(MixedContentMode.alwaysAllow);
      await androidCtrl.setUseWideViewPort(true);
      await androidCtrl.setOnPlatformPermissionRequest(
        (request) => request.grant(),
      );
      if (!kReleaseMode) {
        await androidCtrl.setOnConsoleMessage((consoleMessage) {
          if (consoleMessage.level == JavaScriptLogLevel.error ||
              consoleMessage.level == JavaScriptLogLevel.warning) {
            final sanitized = _redactJwtTokens(consoleMessage.message);
            final clipped = sanitized.length > 260
                ? '${sanitized.substring(0, 260)}...'
                : sanitized;
            AppLogger.warning(
              '[JitsiWebView:${consoleMessage.level.name}] $clipped',
            );
          }
        });
      }
      final currentUa = await controller.getUserAgent();
      await controller.setUserAgent(sanitizeAndroidUserAgent(currentUa));
    }

    if (_disposed) return;
    _controller = controller;
    final domain = info.jitsiDomain.trim().isEmpty
        ? 'meet.jit.si'
        : info.jitsiDomain.trim();
    await controller.loadHtmlString(
      buildJitsiHtml(info),
      baseUrl: 'https://$domain/',
    );
  }

  @override
  Future<void> toggleFilmStrip() async {
    final controller = _controller;
    if (_disposed || controller == null) return;
    try {
      await controller.runJavaScript(
        "window._jitsiApi && window._jitsiApi.executeCommand('toggleFilmStrip');",
      );
    } catch (_) {}
  }

  @override
  Future<void> toggleTileView() async {
    final controller = _controller;
    if (_disposed || controller == null) return;
    try {
      await controller.runJavaScript(
        "window._jitsiApi && window._jitsiApi.executeCommand('toggleTileView');",
      );
    } catch (_) {}
  }

  @override
  Widget buildView(BuildContext context) {
    final controller = _controller;
    if (_disposed || controller == null) {
      return const ColoredBox(color: Color(0xFF09090B));
    }
    if (controller.platform is AndroidWebViewController) {
      return WebViewWidget.fromPlatformCreationParams(
        params: AndroidWebViewWidgetCreationParams(
          controller: controller.platform,
          displayWithHybridComposition: true,
        ),
      );
    }
    return WebViewWidget(controller: controller);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      try {
        await controller.runJavaScript('window._jitsiApi = null;');
        await controller.loadHtmlString('<html></html>');
      } catch (_) {}
    }
  }
}
