import UIKit
import Flutter
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let backgroundTransfer = BackgroundTransferController()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
        name: "ios-delegate-channel",
        binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
        if call.method == "isReduceMotionEnabled" {
          result(UIAccessibility.isReduceMotionEnabled)
        } else if call.method == "getBackgroundTransferEnabled" {
          result(self?.backgroundTransfer.enabled ?? false)
        } else if call.method == "setBackgroundTransferEnabled" {
          guard let enabled = call.arguments as? Bool, let controller = self?.backgroundTransfer else {
            result(FlutterError(code: "invalid_argument", message: "Invalid background transfer setting", details: nil))
            return
          }
          do {
            try controller.setEnabled(enabled)
            result(nil)
          } catch {
            result(FlutterError(code: "background_transfer", message: "Could not enable background transfers", details: nil))
          }
        } else if call.method == "setTransferActive" {
          guard let active = call.arguments as? Bool, let controller = self?.backgroundTransfer else {
            result(FlutterError(code: "invalid_argument", message: "Invalid transfer state", details: nil))
            return
          }
          do {
            try controller.setTransferActive(active)
            result(nil)
          } catch {
            result(FlutterError(code: "background_transfer", message: "Could not start background transfers", details: nil))
          }
        } else {
          result(FlutterMethodNotImplemented)
        }
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

/// Holds an audio session only while enabled and an actual transfer is active.
private final class BackgroundTransferController: NSObject {
  private let preferenceKey = "ls_background_transfer_enabled"
  private var transferActive = false
  private var interrupted = false
  private var player: AVAudioPlayer?
  private var ownsSession = false
  var enabled: Bool { UserDefaults.standard.bool(forKey: preferenceKey) }

  override init() {
    super.init()
    NotificationCenter.default.addObserver(self, selector: #selector(interruptionChanged(_:)),
        name: AVAudioSession.interruptionNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(restoreSession),
        name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(restoreSession),
        name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  func setEnabled(_ value: Bool) throws {
    let previous = enabled
    UserDefaults.standard.set(value, forKey: preferenceKey)
    do {
      try update()
    } catch {
      UserDefaults.standard.set(previous, forKey: preferenceKey)
      stop()
      throw error
    }
  }

  func setTransferActive(_ value: Bool) throws {
    transferActive = value
    try update()
  }

  private func update() throws {
    guard enabled && transferActive else { stop(); return }
    guard !interrupted else { return }
    if player?.isPlaying == true { return }
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
      try session.setActive(true)
      ownsSession = true
      let nextPlayer = try AVAudioPlayer(data: Self.silentWave())
      nextPlayer.numberOfLoops = -1
      nextPlayer.prepareToPlay()
      guard nextPlayer.play() else {
        throw NSError(domain: "LocalSendBackgroundTransfer", code: 1)
      }
      player = nextPlayer
    } catch {
      stop()
      throw error
    }
  }

  private func stop() {
    player?.stop()
    player = nil
    if ownsSession {
      try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
      ownsSession = false
    }
  }

  @objc private func interruptionChanged(_ notification: Notification) {
    guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
          let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
    if type == .began {
      interrupted = true
      stop()
    } else {
      interrupted = false
      let options = AVAudioSession.InterruptionOptions(rawValue:
          notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
      if options.contains(.shouldResume) { try? update() }
    }
  }

  @objc private func restoreSession() {
    interrupted = false
    stop()
    try? update()
  }

  private static func silentWave() -> Data {
    // One second of mono 16-bit PCM; kept in memory, never written to Documents.
    var data = Data()
    func text(_ value: String) { data.append(contentsOf: value.utf8) }
    func u16(_ value: UInt16) {
      var little = value.littleEndian
      withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
    }
    func u32(_ value: UInt32) {
      var little = value.littleEndian
      withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
    }
    text("RIFF"); u32(16036); text("WAVEfmt "); u32(16)
    u16(1); u16(1); u32(8000); u32(16000); u16(2); u16(16)
    text("data"); u32(16000)
    data.append(Data(repeating: 0, count: 16000))
    return data
  }

  deinit { NotificationCenter.default.removeObserver(self) }
}
