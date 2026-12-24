import AppKit

/// The transparent, click-through window that carries the hat.
final class OverlayPanel: NSPanel {
    /// One below the cursor window level: above menus, the Dock, the menu bar
    /// and full-screen apps, but never over the pointer itself. That is what
    /// makes the hat sit on the pointer rather than cover it.
    static let hatLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.cursorWindow)) - 1)

    convenience init(side: CGFloat) {
        self.init(
            contentRect: NSRect(x: 0, y: 0, width: side, height: side),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        level = Self.hatLevel
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isExcludedFromWindowsMenu = true
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// AppKit must not move the panel; the layout already keeps it on screen.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}
