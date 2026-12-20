import Cocoa
import FlutterMacOS

/// Native macOS bridge exposed via MethodChannel("dev.srinivasa.unbloat/native").
///
/// Handles local-only macOS APIs: Full Disk Access check, opening System Settings,
/// revealing items in Finder, moving items to Trash, accurate volume space, and
/// strictly allowlisted administrator commands via NSAppleScript.
/// Zero network access.
private final class UnbloatNativeBridge {
  static let channelName = "dev.srinivasa.unbloat/native"

  /// Allowlist of root-owned cache directories permitted for elevated cleanup.
  private static let allowedAdminDirectories: [String] = [
    "/Library/Developer/CoreSimulator/Caches/dyld",
    "/Library/Caches/com.apple.ATS",
  ]

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "checkFullDiskAccess":
        result(self.hasFullDiskAccess())

      case "openFullDiskAccessSettings":
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
          NSWorkspace.shared.open(url)
        }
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

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func hasFullDiskAccess() -> Bool {
    let fm = FileManager.default
    let home = fm.homeDirectoryForCurrentUser.path
    let probes = [
      "\(home)/Library/Safari/Bookmarks.plist",
      "\(home)/Library/Mail",
      "\(home)/Library/Application Support/com.apple.TCC/TCC.db",
    ]
    for probe in probes {
      if fm.fileExists(atPath: probe) {
        if fm.isReadableFile(atPath: probe) {
          return true
        }
      }
    }
    // Attempt directory listing on Mail folder as a secondary check.
    let mailDir = "\(home)/Library/Mail"
    if (try? fm.contentsOfDirectory(atPath: mailDir)) != nil {
      return true
    }
    return false
  }

  private func moveToTrash(path: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      let fm = FileManager.default
      let url = URL(fileURLWithPath: path)
      guard fm.fileExists(atPath: path) else {
        DispatchQueue.main.async {
          result(["ok": false, "error": "Path does not exist: \(path)"])
        }
        return
      }
      do {
        var resultingURL: NSURL?
        try fm.trashItem(at: url, resultingItemURL: &resultingURL)
        DispatchQueue.main.async {
          result(["ok": true, "trashedPath": resultingURL?.path ?? ""])
        }
      } catch {
        DispatchQueue.main.async {
          result(["ok": false, "error": error.localizedDescription])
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
