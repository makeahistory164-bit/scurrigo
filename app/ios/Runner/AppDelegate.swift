import AVFoundation
import Flutter
import PhotosUI
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate,
  PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate,
  UIAdaptivePresentationControllerDelegate
{
  private var applicationDirectoryChannel: FlutterMethodChannel?
  private var appInfoChannel: FlutterMethodChannel?
  private var shareChannel: FlutterMethodChannel?
  private var photoPickerResult: FlutterResult?
  private weak var activePhotoPicker: UIViewController?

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
      case "takePhoto":
        self.takePhoto(result: result)
      case "openSettings":
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
          result(false)
          return
        }
        UIApplication.shared.open(url) { opened in result(opened) }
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
    guard let presenter = topViewController(), !(presenter is PHPickerViewController),
      !(presenter is UIImagePickerController) else {
      result(FlutterError(
        code: "photo_picker_unavailable",
        message: "Photo picker cannot be presented",
        details: nil
      ))
      return
    }
    // 完了通知なしで閉じたピッカーの呼び出しが残っていても、次の選択を止めない。
    finishPhotoPicker(nil)

    var configuration = PHPickerConfiguration(photoLibrary: .shared())
    configuration.filter = .images
    configuration.selectionLimit = 1
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = self
    photoPickerResult = result
    activePhotoPicker = picker
    presenter.present(picker, animated: true)
    picker.presentationController?.delegate = self
  }

  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    picker.dismiss(animated: true)
    guard activePhotoPicker === picker, let callback = photoPickerResult else { return }
    photoPickerResult = nil
    activePhotoPicker = nil

    guard let provider = results.first?.itemProvider else {
      callback(nil)
      return
    }

    Self.loadImage(from: provider) { image, error in
      DispatchQueue.main.async {
        guard let image else {
          let detail = error.map { error -> String in
            let nsError = error as NSError
            return "\(nsError.domain) \(nsError.code)"
          }
          callback(FlutterError(
            code: "photo_load_failed",
            message: detail ?? "The selected photo cannot be loaded",
            details: nil
          ))
          return
        }

        Self.writePhoto(image, result: callback)
      }
    }
  }

  private static func writePhoto(_ image: UIImage, result: FlutterResult) {
    do {
      let rewritten = Self.resizedImage(image, maximumDimension: 2160)
      guard let data = rewritten.jpegData(compressionQuality: 0.9) else {
        throw ShareError.imageEncodingFailed
      }
      let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("scurrigo-photo-\(UUID().uuidString).jpg")
      try data.write(to: url, options: .atomic)
      result(url.path)
    } catch {
      result(FlutterError(
        code: "photo_write_failed",
        message: error.localizedDescription,
        details: nil
      ))
    }
  }

  private func finishPhotoPicker(_ value: Any?) {
    let callback = photoPickerResult
    photoPickerResult = nil
    activePhotoPicker = nil
    callback?(value)
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    if activePhotoPicker === presentationController.presentedViewController {
      finishPhotoPicker(nil)
    }
  }

  private func takePhoto(result: @escaping FlutterResult) {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      result(FlutterError(code: "camera_unavailable", message: "Camera is unavailable", details: nil))
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      presentCamera(result: result)
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { granted in
        DispatchQueue.main.async {
          if granted {
            self.presentCamera(result: result)
          } else {
            result(FlutterError(code: "camera_denied", message: "Camera access denied", details: nil))
          }
        }
      }
    default:
      result(FlutterError(code: "camera_denied", message: "Camera access denied", details: nil))
    }
  }

  private func presentCamera(result: @escaping FlutterResult) {
    guard let presenter = topViewController(),
      !(presenter is PHPickerViewController), !(presenter is UIImagePickerController) else {
      result(FlutterError(code: "photo_picker_unavailable", message: "Camera cannot be presented", details: nil))
      return
    }
    finishPhotoPicker(nil)
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.cameraCaptureMode = .photo
    picker.delegate = self
    photoPickerResult = result
    activePhotoPicker = picker
    presenter.present(picker, animated: true)
    picker.presentationController?.delegate = self
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    if activePhotoPicker === picker { finishPhotoPicker(nil) }
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    picker.dismiss(animated: true)
    guard activePhotoPicker === picker, let callback = photoPickerResult else { return }
    photoPickerResult = nil
    activePhotoPicker = nil
    guard let image = info[.originalImage] as? UIImage else {
      callback(FlutterError(code: "photo_load_failed", message: "Captured photo cannot be loaded", details: nil))
      return
    }
    Self.writePhoto(image, result: callback)
  }

  /// UIImage として読めない写真もあるので、元データからの読み込みでも試す。
  private static func loadImage(
    from provider: NSItemProvider,
    completion: @escaping (UIImage?, Error?) -> Void
  ) {
    let loadFromData = { (previousError: Error?) in
      let identifier = provider.registeredTypeIdentifiers.first {
        UTType($0)?.conforms(to: .image) == true
      }
      guard let identifier else {
        completion(nil, previousError)
        return
      }
      provider.loadDataRepresentation(forTypeIdentifier: identifier) { data, error in
        completion(data.flatMap(UIImage.init(data:)), error ?? previousError)
      }
    }

    guard provider.canLoadObject(ofClass: UIImage.self) else {
      loadFromData(nil)
      return
    }
    provider.loadObject(ofClass: UIImage.self) { object, error in
      if let image = object as? UIImage {
        completion(image, nil)
      } else {
        loadFromData(error)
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
