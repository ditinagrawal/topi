import AppKit
import Observation
import QuartzCore

/// Counts copies to the clipboard.
///
/// Watches the pasteboard's change counter only. The clipboard's contents
/// are never read, so nothing private is touched and no permission is needed.
@Observable
final class ClipboardDetector: Polled {
    /// Goes up by one each time something new lands on the clipboard.
    private(set) var changes = 0

    /// The pasteboard has no change notification, so the counter is read a
    /// few times a second.
    private static let minimumInterval: CFTimeInterval = 0.2

    @ObservationIgnored private var lastPoll: CFTimeInterval = 0
    @ObservationIgnored private var lastChangeCount = NSPasteboard.general.changeCount

    func poll() {
        let now = CACurrentMediaTime()
        guard now - lastPoll >= Self.minimumInterval else { return }
        lastPoll = now

        let count = NSPasteboard.general.changeCount
        guard count != lastChangeCount else { return }
        lastChangeCount = count
        changes += 1
    }
}
