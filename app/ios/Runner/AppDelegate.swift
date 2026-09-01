import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var applicationDirectoryChannel: FlutterMethodChannel?
  private var appInfoChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    applicationDirectoryChannel = FlutterMethodChannel(
      name: "scurrigo/application_directory",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    applicationDirectoryChannel?.setMethodCallHandler { call, result in
      switch call.method {
      case "documentsDirectory":
        let urls = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        guard let documentsDirectory = urls.first else {
          result(FlutterError(
            code: "documents_directory_unavailable",
            message: "Documents directory is unavailable",
            details: nil
          ))
          return
        }
        result(documentsDirectory.path)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    appInfoChannel = FlutterMethodChannel(
      name: "scurrigo/app_info",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    appInfoChannel?.setMethodCallHandler { call, result in
      switch call.method {
      case "appInfo":
        let info = Bundle.main.infoDictionary
        result([
          "appName": info?["CFBundleDisplayName"] as? String ?? "SCURRIGO",
          "version": info?["CFBundleShortVersionString"] as? String ?? "1.0.0",
          "buildNumber": info?["CFBundleVersion"] as? String ?? "1"
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
