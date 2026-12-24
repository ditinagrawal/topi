import Carbon
import Foundation
import Observation

/// Counts switches of the keyboard input source (the typing language).
///
/// Uses the Text Input Sources notification, which needs no permission.
@Observable
final class InputSourceDetector: NSObject {
    /// Goes up by one each time the input source really changes.
    private(set) var changes = 0

    @ObservationIgnored private var currentID: String?

    override init() {
        super.init()
        currentID = Self.currentSourceID()
        // Topi is never the active app, so the notification has to be
        // delivered immediately rather than held until it is.
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(sourceChanged(_:)),
            name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, suspensionBehavior: .deliverImmediately)
    }

    @objc private func sourceChanged(_ notification: Notification) {
        // The notification can arrive more than once per switch.
        let id = Self.currentSourceID()
        guard id != currentID else { return }
        currentID = id
        changes += 1
    }

    private static func currentSourceID() -> String? {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID)
        else { return nil }
        return Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String
    }
}
