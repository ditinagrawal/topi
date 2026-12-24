import AppKit
import SwiftUI

@main
struct TopiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(settings: appDelegate.settings, resolver: appDelegate.resolver,
                            loginItem: appDelegate.loginItem)
        } label: {
            Image(systemName: Self.menuBarSymbol)
                .accessibilityLabel("Topi")
        }
        .menuBarExtraStyle(.window)
    }

    /// A hat where the system has that symbol, a crown where it doesn't.
    private static let menuBarSymbol: String = {
        let hat = "hat.widebrim.fill"
        return NSImage(systemSymbolName: hat, accessibilityDescription: nil) != nil ? hat : "crown.fill"
    }()
}
