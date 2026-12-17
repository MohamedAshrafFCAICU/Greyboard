import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var captureObserver: NSObjectProtocol?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    let deviceChannel = FlutterMethodChannel(
      name: "com.fcai.greyboard/device_info",
      binaryMessenger: messenger
    )
    deviceChannel.setMethodCallHandler { call, result in
      if call.method == "getDeviceName" {
        let name = UIDevice.current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = UIDevice.current.model.trimmingCharacters(in: .whitespacesAndNewlines)
        result(name.isEmpty ? model : name)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let mediaChannel = FlutterMethodChannel(
      name: "com.fcai.greyboard/media_permissions",
      binaryMessenger: messenger
    )
    mediaChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "checkLiveSessionPermissions":
        let videoGranted = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        let audioGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        result(videoGranted && audioGranted)
      case "requestLiveSessionPermissions":
        AVCaptureDevice.requestAccess(for: .video) { videoGranted in
          if !videoGranted {
            DispatchQueue.main.async { result(false) }
            return
          }
          AVCaptureDevice.requestAccess(for: .audio) { audioGranted in
            DispatchQueue.main.async { result(audioGranted) }
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let windowSecurityChannel = FlutterMethodChannel(
      name: "com.fcai.greyboard/window_security",
      binaryMessenger: messenger
    )
    windowSecurityChannel.setMethodCallHandler { call, result in
      if call.method == "isScreenCaptured" {
        result(UIScreen.main.isCaptured)
      } else if call.method == "setSecureScreen" {
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let captureEventsChannel = FlutterEventChannel(
      name: "com.fcai.greyboard/window_security_events",
      binaryMessenger: messenger
    )
    captureEventsChannel.setStreamHandler(ScreenCaptureStreamHandler(owner: self))
  }

  func setCaptureObserver(_ observer: NSObjectProtocol?) {
    if let existing = captureObserver {
      NotificationCenter.default.removeObserver(existing)
    }
    captureObserver = observer
  }
}

private final class ScreenCaptureStreamHandler: NSObject, FlutterStreamHandler {
  private weak var owner: AppDelegate?

  init(owner: AppDelegate) {
    self.owner = owner
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    events(UIScreen.main.isCaptured)
    let observer = NotificationCenter.default.addObserver(
      forName: UIScreen.capturedDidChangeNotification,
      object: nil,
      queue: .main
    ) { _ in
      events(UIScreen.main.isCaptured)
    }
    owner?.setCaptureObserver(observer)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    owner?.setCaptureObserver(nil)
    return nil
  }
}
