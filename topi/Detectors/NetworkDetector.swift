import Network
import Observation

/// Whether the Mac has lost its network connection.
///
/// `NWPathMonitor` only reports the state of the network interfaces. It
/// sends nothing and needs no permission.
@Observable
final class NetworkDetector {
    private(set) var isOffline = false

    /// The connection must stay down this long before the hat shows, so
    /// hopping between Wi-Fi networks does not flash it.
    private static let offlineDelay = Duration.seconds(2)

    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var offlineTask: Task<Void, Never>?

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let disconnected = path.status == .unsatisfied
            MainActor.assumeIsolated { self?.pathChanged(disconnected: disconnected) }
        }
        monitor.start(queue: .main)
    }

    private func pathChanged(disconnected: Bool) {
        if !disconnected {
            offlineTask?.cancel()
            offlineTask = nil
            if isOffline { isOffline = false }
        } else if !isOffline, offlineTask == nil {
            offlineTask = Task { [weak self] in
                try? await Task.sleep(for: Self.offlineDelay)
                guard !Task.isCancelled, let self else { return }
                self.offlineTask = nil
                self.isOffline = true
            }
        }
    }
}
