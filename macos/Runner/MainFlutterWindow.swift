import Cocoa
import CryptoKit
import FlutterMacOS

/// Native macOS bridge exposed via MethodChannel("dev.srinivasa.unbloat/native").
///
/// Handles local-only macOS APIs: Full Disk Access check, opening System Settings,
/// revealing items in Finder, moving items to Trash, accurate volume space, and
/// strictly allowlisted administrator commands via NSAppleScript.
/// Also handles strictly manual, user-initiated GitHub update checks and
/// SHA-256-verified DMG downloads (never runs automatically in the background).
private final class UnbloatNativeBridge: NSObject, URLSessionDownloadDelegate {
  static let channelName = "dev.srinivasa.unbloat/native"

  private static let allowedUpdateHosts: Set<String> = [
    "github.com",
    "raw.githubusercontent.com",
    "objects.githubusercontent.com",
    "release-assets.githubusercontent.com",
    "api.github.com",
  ]

  /// Allowlist of root-owned cache directories permitted for elevated cleanup.
  private static let allowedAdminDirectories: [String] = [
    "/Library/Developer/CoreSimulator/Caches/dyld",
    "/Library/Caches/com.apple.ATS",
  ]

  private var methodChannel: FlutterMethodChannel?
  private var activeDownloadSession: URLSession?
  private var activeDownloadCompletion: ((Result<URL, Error>) -> Void)?
  private var activeProgressHandler: ((Double) -> Void)?

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    self.methodChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "checkFullDiskAccess":
        result(self.hasFullDiskAccess())

      case "openFullDiskAccessSettings":
        result(self.openFullDiskAccessSettings())

      case "getAppBundlePath":
        result(Bundle.main.bundlePath)

      case "revealAppInFinder":
        let bundleURL = URL(fileURLWithPath: Bundle.main.bundlePath)
        NSWorkspace.shared.activateFileViewerSelecting([bundleURL])
        result(true)

      case "openUrl":
        guard let args = call.arguments as? [String: Any],
              let urlString = args["url"] as? String,
              let url = URL(string: urlString),
              url.scheme == "https" || url.scheme == "http" else {
          result(false)
          return
        }
        NSWorkspace.shared.open(url)
        result(true)

      case "revealInFinder":
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String else {
          result(false)
          return
        }
        let url = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path) {
          NSWorkspace.shared.activateFileViewerSelecting([url])
          result(true)
        } else {
          let parent = url.deletingLastPathComponent()
          if FileManager.default.fileExists(atPath: parent.path) {
            NSWorkspace.shared.open(parent)
            result(true)
          } else {
            result(false)
          }
        }

      case "moveToTrash":
        guard let args = call.arguments as? [String: Any],
              let path = args["path"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing path", details: nil))
          return
        }
        self.moveToTrash(path: path, result: result)

      case "getDiskSpace":
        let path = (call.arguments as? [String: Any])?["path"] as? String ?? "/System/Volumes/Data"
        result(self.getDiskSpace(path: path))

      case "runPrivilegedCommand":
        guard let args = call.arguments as? [String: Any],
              let commandId = args["commandId"] as? String,
              let targetPath = args["targetPath"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing commandId or targetPath", details: nil))
          return
        }
        self.runPrivilegedCommand(commandId: commandId, targetPath: targetPath, result: result)

      case "checkForUpdate":
        guard let args = call.arguments as? [String: Any],
              let manifestUrl = args["manifestUrl"] as? String,
              let apiUrl = args["apiUrl"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing update URLs", details: nil))
          return
        }
        self.checkForUpdate(manifestUrlString: manifestUrl, apiUrlString: apiUrl, result: result)

      case "downloadAndInstallUpdate":
        guard let args = call.arguments as? [String: Any],
              let dmgUrl = args["dmgUrl"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing dmgUrl", details: nil))
          return
        }
        let expectedSha256 = (args["expectedSha256"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let sha256Url = (args["sha256Url"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.downloadAndInstallUpdate(
          dmgUrlString: dmgUrl,
          expectedSha256: expectedSha256,
          sha256UrlString: sha256Url,
          result: result
        )

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func openFullDiskAccessSettings() -> Bool {
    // Prefer the modern System Settings extension URL on macOS 13+ / 27.3;
    // fall back to the legacy Security.prefPane anchor if needed.
    let candidates = [
      "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles",
      "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles",
    ]
    for raw in candidates {
      if let url = URL(string: raw), NSWorkspace.shared.open(url) {
        return true
      }
    }
    return false
  }

  private func hasFullDiskAccess() -> Bool {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path

    // Perform real TCC-protected directory/file reads rather than passive
    // isReadableFile() checks, which can be inaccurate for directories.
    let protectedDirs = [
      "\(home)/Library/Mail",
      "\(home)/Library/Messages",
      "\(home)/Library/Safari",
    ]
    for dir in protectedDirs {
      if (try? fm.contentsOfDirectory(atPath: dir)) != nil {
        return true
      }
    }

    let protectedFiles = [
      "\(home)/Library/Safari/Bookmarks.plist",
      "\(home)/Library/Application Support/com.apple.TCC/TCC.db",
    ]
    for filePath in protectedFiles {
      if let handle = try? FileHandle(forReadingFrom: URL(fileURLWithPath: filePath)) {
        _ = try? handle.read(upToCount: 1)
        try? handle.close()
        return true
      }
    }
    return false
  }

  private func moveToTrash(path: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      let fm = FileManager.default
      let standardizedURL = URL(fileURLWithPath: path).standardizedFileURL
      let standardizedPath = standardizedURL.path

      // Check existence without following a broken symlink target.
      let exists = fm.fileExists(atPath: standardizedPath) ||
        (try? fm.destinationOfSymbolicLink(atPath: standardizedPath)) != nil
      guard exists else {
        DispatchQueue.main.async {
          result(["ok": false, "error": "Path does not exist: \(standardizedPath)"])
        }
        return
      }
      do {
        var resultingURL: NSURL?
        try fm.trashItem(at: standardizedURL, resultingItemURL: &resultingURL)
        DispatchQueue.main.async {
          result(["ok": true, "trashedPath": resultingURL?.path ?? ""])
        }
      } catch {
        let nsError = error as NSError
        let hint: String
        if nsError.code == NSFileWriteNoPermissionError ||
            nsError.code == NSFileReadNoPermissionError ||
            nsError.domain == NSPOSIXErrorDomain && (nsError.code == Int(EACCES) || nsError.code == Int(EPERM)) {
          hint = "Permission denied. Grant Full Disk Access or use the copyable Terminal command."
        } else if nsError.code == NSFileWriteVolumeReadOnlyError {
          hint = "Volume is read-only. Item cannot be moved to Trash."
        } else {
          hint = error.localizedDescription
        }
        DispatchQueue.main.async {
          result(["ok": false, "error": hint])
        }
      }
    }
  }

  private func getDiskSpace(path: String) -> [String: Any] {
    let fallbackPath = FileManager.default.fileExists(atPath: path) ? path : "/"
    let url = URL(fileURLWithPath: fallbackPath)
    do {
      let values = try url.resourceValues(forKeys: [
        .volumeTotalCapacityKey,
        .volumeAvailableCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey,
      ])
      let total = Int64(values.volumeTotalCapacity ?? 0)
      let available = Int64(values.volumeAvailableCapacityForImportantUsage ?? Int64(values.volumeAvailableCapacity ?? 0))
      let used = max(0, total - available)
      return [
        "totalBytes": total,
        "availableBytes": available,
        "usedBytes": used,
      ]
    } catch {
      return [
        "totalBytes": Int64(0),
        "availableBytes": Int64(0),
        "usedBytes": Int64(0),
      ]
    }
  }

  /// Executes only strictly allowlisted administrator operations via native password prompt.
  private func runPrivilegedCommand(commandId: String, targetPath: String, result: @escaping FlutterResult) {
    let resolved = URL(fileURLWithPath: targetPath).standardizedFileURL.resolvingSymlinksInPath().path
    guard !resolved.contains(".."),
          !resolved.hasPrefix("/System"),
          resolved != "/" else {
      result(["ok": false, "error": "Blocked unsafe or SIP-protected path."])
      return
    }

    let scriptCommand: String?
    switch commandId {
    case "clear_dir_contents":
      if Self.allowedAdminDirectories.contains(resolved) {
        let escaped = resolved.replacingOccurrences(of: "'", with: "'\\''")
        scriptCommand = "rm -rf '\(escaped)'/*"
      } else {
        scriptCommand = nil
      }
    case "clear_postgresql_logs":
      if resolved.hasPrefix("/Library/PostgreSQL/") && resolved.hasSuffix("/data/log") {
        let escaped = resolved.replacingOccurrences(of: "'", with: "'\\''")
        scriptCommand = "rm -rf '\(escaped)'/*"
      } else {
        scriptCommand = nil
      }
    default:
      scriptCommand = nil
    }

    guard let command = scriptCommand else {
      result(["ok": false, "error": "Operation is not in the admin allowlist. Use the copyable Terminal command instead."])
      return
    }

    let appleScriptSource = "do shell script \"\(command.replacingOccurrences(of: "\"", with: "\\\""))\" with administrator privileges"
    DispatchQueue.global(qos: .userInitiated).async {
      var errorDict: NSDictionary?
      guard let script = NSAppleScript(source: appleScriptSource) else {
        DispatchQueue.main.async {
          result(["ok": false, "error": "Failed to initialize macOS authorization prompt."])
        }
        return
      }
      _ = script.executeAndReturnError(&errorDict)
      DispatchQueue.main.async {
        if let err = errorDict {
          let message = err[NSAppleScript.errorMessage] as? String ?? "Authorization canceled or failed."
          result(["ok": false, "error": message])
        } else {
          result(["ok": true])
        }
      }
    }
  }

  // MARK: - Manual-Only GitHub Update Checker & SHA-256 Installer

  private func isAllowedHttpsUrl(_ urlString: String) -> URL? {
    guard let url = URL(string: urlString),
          url.scheme?.lowercased() == "https",
          let host = url.host?.lowercased(),
          Self.allowedUpdateHosts.contains(host) else {
      return nil
    }
    return url
  }

  private func emitUpdateProgress(stage: String, fraction: Double, message: String) {
    DispatchQueue.main.async { [weak self] in
      self?.methodChannel?.invokeMethod("onUpdateProgress", arguments: [
        "stage": stage,
        "fraction": fraction,
        "message": message,
      ])
    }
  }

  private func checkForUpdate(
    manifestUrlString: String,
    apiUrlString: String,
    result: @escaping FlutterResult
  ) {
    guard let manifestUrl = isAllowedHttpsUrl(manifestUrlString),
          let apiUrl = isAllowedHttpsUrl(apiUrlString) else {
      result(["ok": false, "error": "Update URL is not in the allowed GitHub host list."])
      return
    }

    var req = URLRequest(url: manifestUrl, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
    req.setValue("Unbloat-macOS", forHTTPHeaderField: "User-Agent")

    URLSession.shared.dataTask(with: req) { [weak self] data, response, _ in
      guard let self = self else { return }
      if let http = response as? HTTPURLResponse,
         http.statusCode == 200,
         let data = data,
         let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
         let version = json["version"] as? String {
        DispatchQueue.main.async {
          result([
            "ok": true,
            "source": "manifest",
            "payload": json,
            "version": version,
          ])
        }
        return
      }

      // Fallback to GitHub Releases API if static manifest is unavailable.
      var apiReq = URLRequest(url: apiUrl, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
      apiReq.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
      apiReq.setValue("Unbloat-macOS", forHTTPHeaderField: "User-Agent")

      URLSession.shared.dataTask(with: apiReq) { apiData, apiResp, apiErr in
        if let apiErr = apiErr {
          DispatchQueue.main.async {
            result(["ok": false, "error": apiErr.localizedDescription])
          }
          return
        }
        guard let apiHttp = apiResp as? HTTPURLResponse,
              apiHttp.statusCode == 200,
              let apiData = apiData,
              let apiJson = try? JSONSerialization.jsonObject(with: apiData) as? [String: Any] else {
          let code = (apiResp as? HTTPURLResponse)?.statusCode ?? 0
          DispatchQueue.main.async {
            result(["ok": false, "error": "Could not reach GitHub Releases (HTTP \(code))."])
          }
          return
        }
        DispatchQueue.main.async {
          result([
            "ok": true,
            "source": "github_api",
            "payload": apiJson,
          ])
        }
      }.resume()
    }.resume()
  }

  private func fetchExpectedSha256(
    expectedSha256: String,
    sha256UrlString: String,
    completion: @escaping (String?) -> Void
  ) {
    let cleaned = expectedSha256.lowercased()
    if cleaned.count == 64 && cleaned.allSatisfy({ $0.isHexDigit }) {
      completion(cleaned)
      return
    }
    guard !sha256UrlString.isEmpty, let url = isAllowedHttpsUrl(sha256UrlString) else {
      completion(nil)
      return
    }
    var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
    req.setValue("Unbloat-macOS", forHTTPHeaderField: "User-Agent")
    URLSession.shared.dataTask(with: req) { data, response, _ in
      guard let http = response as? HTTPURLResponse,
            http.statusCode == 200,
            let data = data,
            let text = String(data: data, encoding: .utf8) else {
        completion(nil)
        return
      }
      let firstToken = text
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .split(whereSeparator: { $0.isWhitespace })
        .first
        .map(String.init)?
        .lowercased() ?? ""
      if firstToken.count == 64 && firstToken.allSatisfy({ $0.isHexDigit }) {
        completion(firstToken)
      } else {
        completion(nil)
      }
    }.resume()
  }

  private func computeFileSha256(url: URL) throws -> String {
    let handle = try FileHandle(forReadingFrom: url)
    defer { try? handle.close() }
    var hasher = SHA256()
    while true {
      let chunk = try handle.read(upToCount: 1024 * 1024) ?? Data()
      if chunk.isEmpty { break }
      hasher.update(data: chunk)
    }
    return hasher.finalize().map { String(format: "%02x", $0) }.joined()
  }

  private func downloadAndInstallUpdate(
    dmgUrlString: String,
    expectedSha256: String,
    sha256UrlString: String,
    result: @escaping FlutterResult
  ) {
    guard let dmgUrl = isAllowedHttpsUrl(dmgUrlString) else {
      result(["ok": false, "error": "Download URL is not in the allowed GitHub host list."])
      return
    }

    emitUpdateProgress(stage: "verifying", fraction: 0.05, message: "Fetching release checksum...")
    fetchExpectedSha256(expectedSha256: expectedSha256, sha256UrlString: sha256UrlString) { [weak self] requiredHash in
      guard let self = self else { return }
      guard let requiredHash = requiredHash else {
        self.emitUpdateProgress(stage: "failed", fraction: 0, message: "Missing SHA-256 checksum for this release.")
        DispatchQueue.main.async {
          result(["ok": false, "error": "Could not verify SHA-256 checksum for this release. Open the release page instead."])
        }
        return
      }

      self.emitUpdateProgress(stage: "downloading", fraction: 0.08, message: "Downloading update DMG...")
      self.activeProgressHandler = { [weak self] frac in
        self?.emitUpdateProgress(
          stage: "downloading",
          fraction: 0.08 + (frac * 0.72),
          message: "Downloading update DMG... \(Int(frac * 100))%"
        )
      }
      self.activeDownloadCompletion = { [weak self] dlResult in
        guard let self = self else { return }
        self.activeDownloadSession?.invalidateAndCancel()
        self.activeDownloadSession = nil
        self.activeProgressHandler = nil
        self.activeDownloadCompletion = nil

        switch dlResult {
        case .failure(let error):
          self.emitUpdateProgress(stage: "failed", fraction: 0, message: error.localizedDescription)
          DispatchQueue.main.async {
            result(["ok": false, "error": error.localizedDescription])
          }

        case .success(let tempDmgUrl):
          DispatchQueue.global(qos: .userInitiated).async {
            self.emitUpdateProgress(stage: "verifying", fraction: 0.85, message: "Verifying SHA-256 checksum...")
            let actualHash: String
            do {
              actualHash = try self.computeFileSha256(url: tempDmgUrl)
            } catch {
              try? FileManager.default.removeItem(at: tempDmgUrl)
              self.emitUpdateProgress(stage: "failed", fraction: 0, message: "Checksum read failed.")
              DispatchQueue.main.async {
                result(["ok": false, "error": "Failed to read downloaded file: \(error.localizedDescription)"])
              }
              return
            }

            guard actualHash == requiredHash else {
              try? FileManager.default.removeItem(at: tempDmgUrl)
              self.emitUpdateProgress(stage: "failed", fraction: 0, message: "SHA-256 mismatch. Download deleted.")
              DispatchQueue.main.async {
                result(["ok": false, "error": "SHA-256 verification failed. The downloaded file was deleted for safety."])
              }
              return
            }

            self.emitUpdateProgress(stage: "installing", fraction: 0.94, message: "Installing update and relaunching...")
            let installResult = self.launchDetachedUpdater(verifiedDmgUrl: tempDmgUrl)
            DispatchQueue.main.async {
              result(installResult)
              if installResult["autoRelaunch"] as? Bool == true {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                  NSApp.terminate(nil)
                }
              }
            }
          }
        }
      }

      let config = URLSessionConfiguration.ephemeral
      config.requestCachePolicy = .reloadIgnoringLocalCacheData
      let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
      self.activeDownloadSession = session
      var req = URLRequest(url: dmgUrl, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 180)
      req.setValue("Unbloat-macOS", forHTTPHeaderField: "User-Agent")
      session.downloadTask(with: req).resume()
    }
  }

  private func launchDetachedUpdater(verifiedDmgUrl: URL) -> [String: Any] {
    let fm = FileManager.default
    let currentBundlePath = Bundle.main.bundlePath
    let targetAppPath = currentBundlePath.hasSuffix(".app") ? currentBundlePath : "/Applications/Unbloat.app"
    let parentDir = URL(fileURLWithPath: targetAppPath).deletingLastPathComponent().path

    // If running from a non-writable location (e.g. inside a read-only DMG),
    // reveal and open the verified DMG for manual drag-and-drop install.
    guard fm.isWritableFile(atPath: parentDir) && !targetAppPath.hasPrefix("/Volumes/") else {
      DispatchQueue.main.async {
        NSWorkspace.shared.activateFileViewerSelecting([verifiedDmgUrl])
        NSWorkspace.shared.open(verifiedDmgUrl)
      }
      return [
        "ok": true,
        "autoRelaunch": false,
        "manualDmgPath": verifiedDmgUrl.path,
      ]
    }

    let stamp = Int(Date().timeIntervalSince1970)
    let mountDir = "\(NSTemporaryDirectory())unbloat_update_mnt_\(stamp)"
    let scriptPath = "\(NSTemporaryDirectory())unbloat_update_\(stamp).sh"
    let pid = ProcessInfo.processInfo.processIdentifier

    let esc = { (s: String) -> String in s.replacingOccurrences(of: "'", with: "'\\''") }
    let script = """
    #!/bin/sh
    set -eu
    PID=\(pid)
    DMG='\(esc(verifiedDmgUrl.path))'
    MNT='\(esc(mountDir))'
    TARGET='\(esc(targetAppPath))'
    STAGE='\(esc("\(parentDir)/.Unbloat.app.updating"))'
    BACKUP='\(esc("\(parentDir)/.Unbloat.app.backup"))'

    while kill -0 "$PID" 2>/dev/null; do
      sleep 0.25
    done

    mkdir -p "$MNT"
    cleanup() {
      hdiutil detach "$MNT" -quiet 2>/dev/null || true
      rm -rf "$MNT" "$DMG" "$STAGE" "$0"
    }
    trap cleanup EXIT

    hdiutil attach -nobrowse -readonly -mountpoint "$MNT" "$DMG" -quiet
    if [ ! -d "$MNT/Unbloat.app" ]; then
      exit 1
    fi

    rm -rf "$STAGE" "$BACKUP"
    ditto "$MNT/Unbloat.app" "$STAGE"
    if [ -d "$TARGET" ]; then
      mv "$TARGET" "$BACKUP"
    fi
    if mv "$STAGE" "$TARGET"; then
      rm -rf "$BACKUP"
    else
      [ -d "$BACKUP" ] && mv "$BACKUP" "$TARGET"
      exit 1
    fi
    open "$TARGET"
    """

    do {
      try script.write(toFile: scriptPath, atomically: true, encoding: .utf8)
      try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptPath)
      let proc = Process()
      proc.executableURL = URL(fileURLWithPath: "/bin/sh")
      proc.arguments = [scriptPath]
      proc.standardOutput = FileHandle.nullDevice
      proc.standardError = FileHandle.nullDevice
      try proc.run()
      return ["ok": true, "autoRelaunch": true]
    } catch {
      try? fm.removeItem(at: verifiedDmgUrl)
      try? fm.removeItem(atPath: scriptPath)
      return ["ok": false, "error": "Failed to launch updater script: \(error.localizedDescription)"]
    }
  }

  // MARK: - URLSessionDownloadDelegate

  func urlSession(
    _ session: URLSession,
    downloadTask: URLSessionDownloadTask,
    didWriteData bytesWritten: Int64,
    totalBytesWritten: Int64,
    totalBytesExpectedToWrite: Int64
  ) {
    guard totalBytesExpectedToWrite > 0 else { return }
    let frac = min(1.0, max(0.0, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
    activeProgressHandler?(frac)
  }

  func urlSession(
    _ session: URLSession,
    downloadTask: URLSessionDownloadTask,
    didFinishDownloadingTo location: URL
  ) {
    if let http = downloadTask.response as? HTTPURLResponse, http.statusCode != 200 {
      activeDownloadCompletion?(.failure(NSError(
        domain: "UnbloatUpdater",
        code: http.statusCode,
        userInfo: [NSLocalizedDescriptionKey: "Download failed (HTTP \(http.statusCode))."]
      )))
      return
    }
    let dest = URL(fileURLWithPath: "\(NSTemporaryDirectory())Unbloat-update-\(Int(Date().timeIntervalSince1970)).dmg")
    do {
      try? FileManager.default.removeItem(at: dest)
      try FileManager.default.moveItem(at: location, to: dest)
      activeDownloadCompletion?(.success(dest))
    } catch {
      activeDownloadCompletion?(.failure(error))
    }
  }

  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
    if let error = error {
      activeDownloadCompletion?(.failure(error))
    }
  }
}

class MainFlutterWindow: NSWindow {
  private let nativeBridge = UnbloatNativeBridge()

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.title = "Unbloat"
    self.minSize = NSSize(width: 1080, height: 700)
    if windowFrame.width < 1260 || windowFrame.height < 800 {
      self.setContentSize(NSSize(width: 1280, height: 820))
      self.center()
    }

    RegisterGeneratedPlugins(registry: flutterViewController)
    nativeBridge.register(with: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}
