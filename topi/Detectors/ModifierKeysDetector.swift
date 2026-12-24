import AppKit
import Observation
import QuartzCore

/// Caps Lock and held modifier keys, both read from the global modifier
/// flags. `NSEvent.modifierFlags` needs no permission and no event monitor.
@Observable
final class ModifierKeysDetector: Polled {
    private(set) var capsLockOn = false
    /// True once ⌘, ⇧, ⌥ or ⌃ has been down for `holdDelay`. The delay keeps
    /// ordinary typing (a quick Shift for a capital) from flashing a hat.
    private(set) var keysHeld = false

    private static let minimumInterval: CFTimeInterval = 1.0 / 30
    private static let holdDelay: CFTimeInterval = 0.3
    /// Fn is left out: arrow and function keys set it on their own.
    private static let watched: NSEvent.ModifierFlags = [.command, .shift, .option, .control]

    @ObservationIgnored private var lastPoll: CFTimeInterval = 0
    @ObservationIgnored private var heldSince: CFTimeInterval?

    func poll() {
        let now = CACurrentMediaTime()
        guard now - lastPoll >= Self.minimumInterval else { return }
        lastPoll = now

        let flags = NSEvent.modifierFlags
        let caps = flags.contains(.capsLock)
        if caps != capsLockOn { capsLockOn = caps }

        var held = false
        if flags.isDisjoint(with: Self.watched) {
            heldSince = nil
        } else {
            let since = heldSince ?? now
            heldSince = since
            held = now - since >= Self.holdDelay
        }
        if held != keysHeld { keysHeld = held }
    }
}
