import Flutter
import PhotosUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate,
  PHPickerViewControllerDelegate
{
  private var applicationDirectoryChannel: FlutterMethodChannel?
  private var appInfoChannel: FlutterMethodChannel?
  private var shareChannel: FlutterMethodChannel?
  private var photoPickerResult: FlutterResult?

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
    shareChannel = FlutterMethodChannel(
      name: "scurrigo/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    shareChannel?.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(
          code: "share_unavailable",
          message: "Share service is unavailable",
          details: nil
        ))
        return
      }
      switch call.method {
      case "pickPhoto":
        self.presentPhotoPicker(result: result)
      case "shareImage":
        guard
          let arguments = call.arguments as? [String: Any],
          let path = arguments["path"] as? String,
          FileManager.default.fileExists(atPath: path)
        else {
          result(FlutterError(
            code: "invalid_image_path",
            message: "The shared image does not exist",
            details: nil
          ))
          return
        }
        self.presentShareSheet(path: path, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func presentPhotoPicker(result: @escaping FlutterResult) {
    guard photoPickerResult == nil, let presenter = topViewController() else {
      result(FlutterError(
        code: "photo_picker_unavailable",
        message: "Photo picker cannot be presented",
        details: nil
      ))
      return
    }

    var configuration = PHPickerConfiguration(photoLibrary: .shared())
    configuration.filter = .images
    configuration.selectionLimit = 1
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = self
    photoPickerResult = result
    presenter.present(picker, animated: true)
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard let callback = photoPickerResult else { return }
    photoPickerResult = nil

    guard let provider = results.first?.itemProvider else {
      callback(nil)
      return
    }
    guard provider.canLoadObject(ofClass: UIImage.self) else {
      callback(FlutterError(
        code: "photo_unavailable",
        message: "The selected photo cannot be loaded",
        details: nil
      ))
      return
    }

    provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
      DispatchQueue.main.async {
        guard self != nil else {
          callback(FlutterError(
            code: "photo_unavailable",
            message: "Photo service is unavailable",
            details: nil
          ))
          return
        }
        guard error == nil, let image = object as? UIImage else {
          callback(FlutterError(
            code: "photo_load_failed",
            message: error?.localizedDescription ?? "The selected photo cannot be loaded",
            details: nil
          ))
          return
        }

        do {
          let rewritten = Self.resizedImage(image, maximumDimension: 2160)
          guard let data = rewritten.jpegData(compressionQuality: 0.9) else {
            throw ShareError.imageEncodingFailed
          }
          let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("scurrigo-photo-\(UUID().uuidString).jpg")
          try data.write(to: url, options: .atomic)
          callback(url.path)
        } catch {
          callback(FlutterError(
            code: "photo_write_failed",
            message: error.localizedDescription,
            details: nil
          ))
        }
      }
    }
  }

  private func presentShareSheet(path: String, result: @escaping FlutterResult) {
    guard let presenter = topViewController() else {
      result(FlutterError(
        code: "share_sheet_unavailable",
        message: "Share sheet cannot be presented",
        details: nil
      ))
      return
    }

    let controller = UIActivityViewController(
      activityItems: [URL(fileURLWithPath: path)],
      applicationActivities: nil
    )
    controller.popoverPresentationController?.sourceView = presenter.view
    controller.popoverPresentationController?.sourceRect = CGRect(
      x: presenter.view.bounds.midX,
      y: presenter.view.bounds.midY,
      width: 1,
      height: 1
    )
    // FlutterResult は2回呼ぶと落ちるので、完了の通知は最初の1回だけ返す。
    var replied = false
    controller.completionWithItemsHandler = { _, completed, _, _ in
      guard !replied else { return }
      replied = true
      result(completed)
    }
    presenter.present(controller, animated: true)
  }

  private func topViewController() -> UIViewController? {
    let activeWindow = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first { $0.isKeyWindow }
    var controller = activeWindow?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }

  private static func resizedImage(_ image: UIImage, maximumDimension: CGFloat) -> UIImage {
    let longestSide = max(image.size.width, image.size.height)
    let scale = longestSide > maximumDimension ? maximumDimension / longestSide : 1
    let targetSize = CGSize(
      width: max(1, image.size.width * scale),
      height: max(1, image.size.height * scale)
    )
    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 1
    format.opaque = true
    return UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
      image.draw(in: CGRect(origin: .zero, size: targetSize))
    }
  }
}

private enum ShareError: Error {
  case imageEncodingFailed
}
