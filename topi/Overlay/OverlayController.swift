import AppKit
import Observation
import QuartzCore
import SwiftUI

/// Owns the hat panel and keeps it on the pointer.
///
/// While the pointer moves with a hat on, a display link for the screen under
/// the pointer moves the panel once per frame. After `idleDelay` without
/// movement, or with no hat to show, the link pauses and a slow timer watches
/// for the next movement and keeps the polled detectors fed.
final class OverlayController: NSObject {
    private static let idleDelay: CFTimeInterval = 0.5
    private static let idleInterval: TimeInterval = 0.06

    private let resolver: HatResolver
    private let pointerShape: PointerShapeDetector
    private let polled: [any Polled]
    private let panel: OverlayPanel
    private let host: NSView

    private var displayLink: CADisplayLink?
    private var idleTimer: Timer?
    /// The screen the display link belongs to, and its frame.
    private var linkScreenNumber: CGDirectDisplayID?
    private var screenFrame = CGRect.zero

    private var lastCursor = CGPoint(x: CGFloat.nan, y: CGFloat.nan)
    private var lastMoveTime: CFTimeInterval = 0
    private var contentShift = CGSize.zero
    private var hatVisible = false
    private var hatHiddenSince: CFTimeInterval = 0

    private var suspendReasons: Set<SuspendReason> = []
    private var started = false

    init(resolver: HatResolver, settings: TopiSettings, pointerShape: PointerShapeDetector, polled: [any Polled]) {
        self.resolver = resolver
        self.pointerShape = pointerShape
        self.polled = polled

        let side = OverlayLayout.panelSide
        panel = OverlayPanel(side: side)
        let hosting = NSHostingView(rootView: HatOverlayView(resolver: resolver, settings: settings, pointerShape: pointerShape))
        hosting.sizingOptions = []
        hosting.frame = NSRect(x: 0, y: 0, width: side, height: side)
        host = hosting
        super.init()

        // The hosting view sits in a plain container so it can slide inside
        // the panel when the pointer is near a screen edge.
        let container = NSView(frame: NSRect(x: 0, y: 0, width: side, height: side))
        container.addSubview(hosting)
        panel.contentView = container
    }

    func start() {
        guard !started else { return }
        started = true
        registerObservers()
        trackHatState()
        panel.orderFrontRegardless()
        startTracking()
    }

    // MARK: - Ticks

    @objc private func displayTick(_ link: CADisplayLink) {
        step()
        let now = CACurrentMediaTime()
        let cursorResting = now - lastMoveTime > Self.idleDelay
        let nothingToShow = !hatVisible && now - hatHiddenSince > Self.idleDelay
        if cursorResting || nothingToShow { enterIdle() }
    }

    @objc private func idleTick(_ timer: Timer) {
        if step(), hatVisible { exitIdle() }
    }

    /// Feeds the polled detectors and moves the panel if the pointer moved.
    /// Returns whether it moved.
    @discardableResult
    private func step() -> Bool {
        for detector in polled { detector.poll() }
        // The pointer's shape only matters while it is wearing something.
        if hatVisible { pointerShape.poll() }

        let cursor = NSEvent.mouseLocation
        guard cursor != lastCursor else { return false }
        lastCursor = cursor
        lastMoveTime = CACurrentMediaTime()
        if !Self.frame(screenFrame, contains: cursor) { retarget(to: cursor) }

        let frame = OverlayLayout.panelFrame(cursor: cursor, screen: screenFrame)
        panel.setFrameOrigin(frame.origin)
        if frame.shift != contentShift {
            contentShift = frame.shift
            host.setFrameOrigin(NSPoint(x: frame.shift.width, y: frame.shift.height))
        }
        return true
    }

    // MARK: - Display link and idle timer

    private func startTracking() {
        guard started, suspendReasons.isEmpty else { return }
        lastCursor = CGPoint(x: CGFloat.nan, y: CGFloat.nan)
        lastMoveTime = CACurrentMediaTime()
        hatHiddenSince = lastMoveTime
        retarget(to: NSEvent.mouseLocation, force: true)
        exitIdle()
        step()
    }

    private func stopTracking() {
        idleTimer?.invalidate()
        idleTimer = nil
        displayLink?.invalidate()
        displayLink = nil
        linkScreenNumber = nil
    }

    private func enterIdle() {
        guard idleTimer == nil else { return }
        displayLink?.isPaused = true
        let timer = Timer(timeInterval: Self.idleInterval, target: self,
                          selector: #selector(idleTick(_:)), userInfo: nil, repeats: true)
        timer.tolerance = Self.idleInterval / 4
        RunLoop.main.add(timer, forMode: .common)
        idleTimer = timer
    }

    private func exitIdle() {
        idleTimer?.invalidate()
        idleTimer = nil
        lastMoveTime = CACurrentMediaTime()
        displayLink?.isPaused = false
    }

    /// Points the display link at the screen that contains `cursor`.
    private func retarget(to cursor: CGPoint, force: Bool = false) {
        let screens = NSScreen.screens
        guard let screen = screens.first(where: { Self.frame($0.frame, contains: cursor) })
            ?? (force ? NSScreen.main ?? screens.first : nil)
        else { return }

        screenFrame = screen.frame
        let number = screen.displayID
        guard force || number != linkScreenNumber || displayLink == nil else { return }

        let wasPaused = displayLink?.isPaused ?? false
        displayLink?.invalidate()
        let link = screen.displayLink(target: self, selector: #selector(displayTick(_:)))
        let fps = Float(max(screen.maximumFramesPerSecond, 60))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: fps, preferred: fps)
        link.isPaused = wasPaused
        link.add(to: .main, forMode: .common)
        displayLink = link
        linkScreenNumber = number
    }

    /// Inclusive on every edge: the pointer can sit exactly on a screen's far edge.
    private static func frame(_ frame: CGRect, contains point: CGPoint) -> Bool {
        !frame.isEmpty
            && point.x >= frame.minX && point.x <= frame.maxX
            && point.y >= frame.minY && point.y <= frame.maxY
    }

    // MARK: - Hat state

    /// Wakes the display link as soon as a hat appears, so it pops in on the
    /// pointer rather than where the idle timer last left the panel.
    private func trackHatState() {
        let visible = withObservationTracking {
            resolver.hat != nil
        } onChange: { [weak self] in
            Task { @MainActor in self?.trackHatState() }
        }
        guard visible != hatVisible else { return }
        hatVisible = visible
        if visible {
            guard suspendReasons.isEmpty, started else { return }
            exitIdle()
            step()
        } else {
            hatHiddenSince = CACurrentMediaTime()
        }
    }

    // MARK: - Screens, sleep, lock

    private enum SuspendReason: Hashable {
        case screenLocked, screensaver, displaySleep, systemSleep, sessionInactive
    }

    private struct SuspendEvent {
        let reason: SuspendReason
        let suspends: Bool
    }

    /// Lock and screensaver have no public API; these distributed notification
    /// names are undocumented but need no permission and no private symbols.
    private static let suspendEvents: [Notification.Name: SuspendEvent] = [
        Notification.Name("com.apple.screenIsLocked"): SuspendEvent(reason: .screenLocked, suspends: true),
        Notification.Name("com.apple.screenIsUnlocked"): SuspendEvent(reason: .screenLocked, suspends: false),
        Notification.Name("com.apple.screensaver.didstart"): SuspendEvent(reason: .screensaver, suspends: true),
        Notification.Name("com.apple.screensaver.didstop"): SuspendEvent(reason: .screensaver, suspends: false),
        NSWorkspace.screensDidSleepNotification: SuspendEvent(reason: .displaySleep, suspends: true),
        NSWorkspace.screensDidWakeNotification: SuspendEvent(reason: .displaySleep, suspends: false),
        NSWorkspace.willSleepNotification: SuspendEvent(reason: .systemSleep, suspends: true),
        NSWorkspace.didWakeNotification: SuspendEvent(reason: .systemSleep, suspends: false),
        NSWorkspace.sessionDidResignActiveNotification: SuspendEvent(reason: .sessionInactive, suspends: true),
        NSWorkspace.sessionDidBecomeActiveNotification: SuspendEvent(reason: .sessionInactive, suspends: false),
    ]

    private func registerObservers() {
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()
        for name in Self.suspendEvents.keys {
            if name.rawValue.hasPrefix("com.apple.") {
                // Topi is never the active app, so ask for immediate delivery.
                distributed.addObserver(self, selector: #selector(suspendEvent(_:)), name: name,
                                        object: nil, suspensionBehavior: .deliverImmediately)
            } else {
                workspace.addObserver(self, selector: #selector(suspendEvent(_:)), name: name, object: nil)
            }
        }
    }

    @objc private func screensChanged(_ notification: Notification) {
        guard suspendReasons.isEmpty else { return }
        stopTracking()
        startTracking()
    }

    @objc private func suspendEvent(_ notification: Notification) {
        guard let event = Self.suspendEvents[notification.name] else { return }
        let wasSuspended = !suspendReasons.isEmpty
        if event.suspends {
            suspendReasons.insert(event.reason)
        } else {
            suspendReasons.remove(event.reason)
            // Unlocking or waking also ends the screensaver, even if its own
            // "did stop" notification was missed.
            if event.reason != .screensaver { suspendReasons.remove(.screensaver) }
        }

        let isSuspended = !suspendReasons.isEmpty
        guard isSuspended != wasSuspended else { return }
        if isSuspended {
            stopTracking()
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
            startTracking()
        }
    }
}

private extension NSScreen {
    var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}
