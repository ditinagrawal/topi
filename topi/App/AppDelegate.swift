import AppKit

/// Creates the detectors, the resolver and the pointer overlay, and keeps them
/// alive for as long as the app runs.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = TopiSettings()
    let loginItem = LoginItem()
    let resolver: HatResolver

    private let keys = ModifierKeysDetector()
    private let clipboard = ClipboardDetector()
    private let pointerShape = PointerShapeDetector()
    private var overlay: OverlayController?

    override init() {
        resolver = HatResolver(
            settings: settings, keys: keys, inputSource: InputSourceDetector(), mic: MicDetector(),
            soundOutput: SoundOutputDetector(), clipboard: clipboard, network: NetworkDetector(),
            battery: BatteryDetector())
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOlderCopies()
        let overlay = OverlayController(resolver: resolver, settings: settings, pointerShape: pointerShape,
                                        polled: [keys, clipboard])
        overlay.start()
        self.overlay = overlay
    }

    /// Two copies would put two hats on the pointer, so the newest one wins.
    private func quitOlderCopies() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        where app != .current {
            app.terminate()
        }
    }
}
