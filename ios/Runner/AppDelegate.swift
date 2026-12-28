import Flutter
import UIKit
import Vision
import ImageIO

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RevAPKLocalOCR") else { return }
    let channel = FlutterMethodChannel(name: "revapk/ocr", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "recognize" else { result(FlutterMethodNotImplemented); return }
      guard let args = call.arguments as? [String: Any],
            let data = (args["bytes"] as? FlutterStandardTypedData)?.data,
            data.count > 0, data.count <= 2 * 1024 * 1024 else {
        result(FlutterError(code: "OCR_FAILED", message: "Image must be at most 2 MiB", details: nil)); return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let response: Any
        do {
          guard #available(iOS 13.0, *),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source) as String?,
              ["public.png", "public.jpeg"].contains(type),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
              let width = properties[kCGImagePropertyPixelWidth as String] as? Int,
              let height = properties[kCGImagePropertyPixelHeight as String] as? Int,
              (1...4096).contains(width), (1...4096).contains(height), width * height <= 8_000_000,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            DispatchQueue.main.async { result(FlutterError(code: "OCR_FAILED", message: "Unsupported image format or dimensions", details: nil)) }
            return
          }
          let request = VNRecognizeTextRequest()
          request.recognitionLevel = .accurate
          request.usesLanguageCorrection = false
          try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
          let text = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
          response = String(text.prefix(32768))
        } catch {
          response = FlutterError(code: "OCR_FAILED", message: "Local text recognition failed", details: nil)
        }
        DispatchQueue.main.async { result(response) }
      }
    }
  }
}
