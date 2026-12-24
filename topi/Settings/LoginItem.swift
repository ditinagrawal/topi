import Observation
import ServiceManagement

/// Starts Topi when the user logs in, through the system's login items.
@Observable
final class LoginItem {
    private(set) var isEnabled = false
    /// Shown under the switch when the system needs something from the user.
    private(set) var note: String?

    init() { refresh() }

    func refresh() {
        let status = SMAppService.mainApp.status
        isEnabled = status == .enabled
        if status == .requiresApproval {
            note = "Allow Topi in System Settings › General › Login Items."
        } else if isEnabled {
            note = nil
        }
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            note = nil
        } catch {
            note = enabled ? "Topi couldn't be added to your login items." : "Topi couldn't be removed from your login items."
        }
        refresh()
    }
}
