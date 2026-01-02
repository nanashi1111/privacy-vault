import Flutter
import UIKit
import Photos

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      // ── Icon switching channel ──────────────────────────────────
      let iconChannel = FlutterMethodChannel(
        name: "com.calculator.vault/icon",
        binaryMessenger: controller.binaryMessenger
      )
      iconChannel.setMethodCallHandler { [weak self] (call, result) in
        guard call.method == "setIcon" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let args = call.arguments as? [String: Any],
              let iconId = args["iconId"] as? String else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing iconId", details: nil))
          return
        }
        self?.setAlternateIcon(iconId: iconId, result: result)
      }

      // ── Media channel (Photos library) ─────────────────────────
      let mediaChannel = FlutterMethodChannel(
        name: "com.bebu.media_channel",
        binaryMessenger: controller.binaryMessenger
      )
      mediaChannel.setMethodCallHandler { [weak self] (call, result) in
        switch call.method {
        case "getMediaFiles":
          let args = call.arguments as? [String: Any]
          let type = args?["type"] as? String ?? "all"
          self?.getMediaFiles(type: type, result: result)
        case "deleteFile":
          let args = call.arguments as? [String: Any]
          let path = args?["path"] as? String ?? ""
          self?.deleteFile(path: path, result: result)
        case "scanFile":
          // No-op on iOS — files are managed by the Photos framework
          result(true)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  // MARK: - Icon switching

  private func setAlternateIcon(iconId: String, result: @escaping FlutterResult) {
    guard UIApplication.shared.supportsAlternateIcons else {
      result(FlutterError(code: "UNSUPPORTED", message: "Alternate icons not supported", details: nil))
      return
    }
    let iconName: String? = iconId == "calculator" ? nil : "Icon_\(iconId)"
    UIApplication.shared.setAlternateIconName(iconName) { error in
      if let error = error {
        result(FlutterError(code: "ICON_ERROR", message: error.localizedDescription, details: nil))
      } else {
        result(true)
      }
    }
  }

  // MARK: - Media channel (Photos library)

  /// Temporary directory used for exporting PHAssets so Flutter can read them
  /// via file path.
  private lazy var mediaExportDir: String = {
    let dir = (NSTemporaryDirectory() as NSString).appendingPathComponent("media_export")
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    return dir
  }()

  private func getMediaFiles(type: String, result: @escaping FlutterResult) {
    let handler: (PHAuthorizationStatus) -> Void = { [weak self] status in
      guard let self = self else { return }
      let granted: Bool
      if #available(iOS 14, *) {
        granted = status == .authorized || status == .limited
      } else {
        granted = status == .authorized
      }
      guard granted else {
        DispatchQueue.main.async { result([]) }
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        self.fetchAssets(type: type, result: result)
      }
    }

    if #available(iOS 14, *) {
      PHPhotoLibrary.requestAuthorization(for: .readWrite, handler: handler)
    } else {
      PHPhotoLibrary.requestAuthorization(handler)
    }
  }

  private func fetchAssets(type: String, result: @escaping FlutterResult) {
    let fetchOptions = PHFetchOptions()
    fetchOptions.sortDescriptors = [NSSortDescriptor(key: "modificationDate", ascending: false)]
    // Only fetch images and videos (skip unknown types)
    switch type {
    case "images":
      fetchOptions.predicate = NSPredicate(format: "mediaType = %d", PHAssetMediaType.image.rawValue)
    case "videos":
      fetchOptions.predicate = NSPredicate(format: "mediaType = %d", PHAssetMediaType.video.rawValue)
    case "audio":
      fetchOptions.predicate = NSPredicate(format: "mediaType = %d", PHAssetMediaType.audio.rawValue)
    default:
      fetchOptions.predicate = NSPredicate(format: "mediaType = %d OR mediaType = %d",
                                           PHAssetMediaType.image.rawValue,
                                           PHAssetMediaType.video.rawValue)
    }

    let assets = PHAsset.fetchAssets(with: fetchOptions)
    let group = DispatchGroup()
    var files: [[String: Any]] = []
    let lock = NSLock()

    let imageOptions = PHImageRequestOptions()
    imageOptions.isNetworkAccessAllowed = true
    imageOptions.isSynchronous = false
    imageOptions.version = .current

    let videoOptions = PHVideoRequestOptions()
    videoOptions.isNetworkAccessAllowed = true
    videoOptions.version = .current

    assets.enumerateObjects { [weak self] (asset, _, _) in
      guard let self = self else { return }
      let mediaType: String
      switch asset.mediaType {
      case .image: mediaType = "image"
      case .video: mediaType = "video"
      case .audio: mediaType = "audio"
      default: return
      }

      let resources = PHAssetResource.assetResources(for: asset)
      guard let resource = resources.first else { return }

      let name = resource.originalFilename
      let date = Int(asset.modificationDate?.timeIntervalSince1970 ?? 0)
      let uti = resource.uniformTypeIdentifier
      let mimeType = self.mimeTypeFromUTI(uti)
      // Sanitise the local identifier so it's a valid filename component
      let safeId = asset.localIdentifier
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: ":", with: "-")
      let tempPath = (self.mediaExportDir as NSString).appendingPathComponent("\(safeId)_\(name)")

      // If already exported, reuse it
      if FileManager.default.fileExists(atPath: tempPath) {
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: tempPath)[.size] as? Int) ?? 0
        let entry: [String: Any] = [
          "id": abs(asset.localIdentifier.hashValue),
          "name": name,
          "path": tempPath,
          "size": fileSize,
          "date": date,
          "mimeType": mimeType,
          "mediaType": mediaType,
        ]
        lock.lock()
        files.append(entry)
        lock.unlock()
        return
      }

      group.enter()

      if asset.mediaType == .video {
        PHImageManager.default().requestAVAsset(forVideo: asset, options: videoOptions) { avAsset, _, _ in
          defer { group.leave() }
          guard let urlAsset = avAsset as? AVURLAsset else { return }
          do {
            try FileManager.default.copyItem(at: urlAsset.url, to: URL(fileURLWithPath: tempPath))
            let fileSize = (try? FileManager.default.attributesOfItem(atPath: tempPath)[.size] as? Int) ?? 0
            let entry: [String: Any] = [
              "id": abs(asset.localIdentifier.hashValue),
              "name": name,
              "path": tempPath,
              "size": fileSize,
              "date": date,
              "mimeType": mimeType,
              "mediaType": mediaType,
            ]
            lock.lock()
            files.append(entry)
            lock.unlock()
          } catch { /* skip */ }
        }
      } else {
        // Image (or audio) — request full-size image data and write to disk
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: imageOptions) { data, dataUTI, _, _ in
          defer { group.leave() }
          guard let data = data else { return }
          do {
            try data.write(to: URL(fileURLWithPath: tempPath))
            let entry: [String: Any] = [
              "id": abs(asset.localIdentifier.hashValue),
              "name": name,
              "path": tempPath,
              "size": data.count,
              "date": date,
              "mimeType": dataUTI.flatMap { self.mimeTypeFromUTI($0) } ?? mimeType,
              "mediaType": mediaType,
            ]
            lock.lock()
            files.append(entry)
            lock.unlock()
          } catch { /* skip */ }
        }
      }
    }

    group.notify(queue: .main) {
      let sorted = files.sorted { ($0["date"] as? Int ?? 0) > ($1["date"] as? Int ?? 0) }
      result(sorted)
    }
  }

  private func deleteFile(path: String, result: @escaping FlutterResult) {
    let fm = FileManager.default
    if fm.fileExists(atPath: path) {
      do {
        try fm.removeItem(atPath: path)
        result(true)
      } catch {
        result(false)
      }
    } else {
      result(true)
    }
  }

  private func mimeTypeFromUTI(_ uti: String) -> String {
    let u = uti.lowercased()
    if u.contains("jpeg") || u.contains("jpg") { return "image/jpeg" }
    if u.contains("png") { return "image/png" }
    if u.contains("gif") { return "image/gif" }
    if u.contains("heic") || u.contains("heif") { return "image/heic" }
    if u.contains("webp") { return "image/webp" }
    if u.contains("bmp") { return "image/bmp" }
    if u.contains("mpeg-4") || u.contains("mp4") { return "video/mp4" }
    if u.contains("quicktime") || u.contains("mov") { return "video/quicktime" }
    if u.contains("avi") { return "video/avi" }
    if u.contains("mp3") || u.contains("mpeg.layer3") { return "audio/mpeg" }
    if u.contains("wav") { return "audio/wav" }
    if u.contains("aac") { return "audio/aac" }
    if u.contains("image") { return "image/jpeg" }
    if u.contains("video") { return "video/mp4" }
    if u.contains("audio") { return "audio/mpeg" }
    return "application/octet-stream"
  }
}
