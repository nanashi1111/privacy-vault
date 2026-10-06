import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var nativeChannel: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    setUpNativeChannel(flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }

  /// `privacy_vault/native`:
  /// - setContentProtection(bool): hide the window from screenshots,
  ///   screen recording and screen sharing (NSWindow.sharingType = .none).
  /// - emits systemEvent("screenLocked" | "sleep") so the app can lock.
  private func setUpNativeChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "privacy_vault/native", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setContentProtection":
        let enabled = (call.arguments as? Bool) ?? false
        self?.sharingType = enabled ? .none : .readOnly
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    nativeChannel = channel

    DistributedNotificationCenter.default().addObserver(
      self, selector: #selector(onScreenLocked),
      name: NSNotification.Name("com.apple.screenIsLocked"), object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(onSleep),
      name: NSWorkspace.willSleepNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(onScreenLocked),
      name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
  }

  @objc private func onScreenLocked() {
    nativeChannel?.invokeMethod("systemEvent", arguments: "screenLocked")
  }

  @objc private func onSleep() {
    nativeChannel?.invokeMethod("systemEvent", arguments: "sleep")
  }
}
