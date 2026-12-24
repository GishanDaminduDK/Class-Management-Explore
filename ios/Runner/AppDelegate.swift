import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let registerFiles = RegisterFiles()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    registerFiles.install(engineBridge.applicationRegistrar.messenger())
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

final class RegisterFiles: NSObject, UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate {
    private var pending: FlutterResult?
    private var importing = false
    private let cache = FileManager.default.temporaryDirectory.appendingPathComponent("RegisterExports", isDirectory: true)
    private var exported: URL?
    private var channel: FlutterMethodChannel?
    func install(_ messenger: FlutterBinaryMessenger) {
        try? FileManager.default.removeItem(at: cache)
        channel = FlutterMethodChannel(name: "register/files", binaryMessenger: messenger)
        channel?.setMethodCallHandler { [weak self] call, result in
            self?.handle(call, result)
        }
    }
    private var failure: FlutterError {
        FlutterError(code: "files", message: nil, details: nil)
    }
    private func finish(_ value: Any?) {
        if let url = exported { try? FileManager.default.removeItem(at: url) }
        exported = nil
        let callback = pending
        pending = nil
        callback?(value)
    }
    private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
        let manager = FileManager.default
        guard pending == nil else { result(failure); return }
        pending = result
        do {
            if call.method == "directory" {
                var dir = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true).appendingPathComponent("Register", isDirectory: true)
                try manager.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
                var attributes = URLResourceValues()
                attributes.isExcludedFromBackup = true
                try dir.setResourceValues(attributes)
                finish(dir.path)
                return
            }
            guard let root = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap({ $0.windows }).first(where: { $0.isKeyWindow })?.rootViewController else { finish(failure); return }
            var host = root
            while let top = host.presentedViewController { host = top }
            importing = call.method == "read"
            let picker: UIDocumentPickerViewController
            if importing {
                picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: false)
            } else {
                guard let args = call.arguments as? [String: String], let name = args["name"], !name.contains("/"), let text = args["content"] else { finish(failure); return }
                try manager.createDirectory(at: cache, withIntermediateDirectories: true)
                let url = cache.appendingPathComponent(name)
                exported = url
                try Data(text.utf8).write(to: url, options: [.atomic, .completeFileProtection])
                if call.method == "share" {
                    let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
                    activity.popoverPresentationController?.sourceView = host.view
                    activity.popoverPresentationController?.sourceRect = CGRect(x: host.view.bounds.midX, y: host.view.bounds.midY, width: 1, height: 1)
                    activity.completionWithItemsHandler = { _, completed, _, error in
                        if error != nil { self.finish(self.failure) } else { self.finish(completed) }
                    }
                    host.present(activity, animated: true)
                    return
                }
                picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
            }
            picker.delegate = self
            picker.presentationController?.delegate = self
            host.present(picker, animated: true)
        } catch { finish(failure) }
    }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(nil) }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { finish(nil) }
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { finish(nil); return }
        if !importing { finish(true); return }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= 64 * 1024 * 1024 else { finish(failure); return }
            finish(try String(contentsOf: url, encoding: .utf8))
        } catch { finish(failure) }
    }
}
