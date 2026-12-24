import Observation

/// Decides which single hat the pointer wears right now.
///
/// Something that happens in a moment (a copy, a language switch, a new sound
/// output) shows its hat briefly on top of everything else. Otherwise the
/// first state that is on wins, in this order: held keys, Caps Lock,
/// microphone, low battery, offline. With nothing going on, the pointer wears
/// the always-on hat if the user asked for one, and nothing if not.
@Observable
final class HatResolver {
    /// The hat to show, or nil for a bare pointer.
    private(set) var hat: Hat?
    /// Goes up when a momentary hat is asked for while it is already showing,
    /// so the view can give it a small bounce.
    private(set) var pulse = 0

    private static let previewSeconds = 1.6

    @ObservationIgnored private let settings: TopiSettings
    @ObservationIgnored private let keys: ModifierKeysDetector
    @ObservationIgnored private let inputSource: InputSourceDetector
    @ObservationIgnored private let mic: MicDetector
    @ObservationIgnored private let soundOutput: SoundOutputDetector
    @ObservationIgnored private let clipboard: ClipboardDetector
    @ObservationIgnored private let network: NetworkDetector
    @ObservationIgnored private let battery: BatteryDetector

    /// Copies of the published values, so deciding never reads `hat` itself.
    @ObservationIgnored private var shown: Hat?
    @ObservationIgnored private var resting: Hat?
    @ObservationIgnored private var flash: Hat?
    @ObservationIgnored private var flashTask: Task<Void, Never>?
    @ObservationIgnored private var seenCounts: [Trigger: Int] = [:]

    init(settings: TopiSettings, keys: ModifierKeysDetector, inputSource: InputSourceDetector,
         mic: MicDetector, soundOutput: SoundOutputDetector, clipboard: ClipboardDetector,
         network: NetworkDetector, battery: BatteryDetector) {
        self.settings = settings
        self.keys = keys
        self.inputSource = inputSource
        self.mic = mic
        self.soundOutput = soundOutput
        self.clipboard = clipboard
        self.network = network
        self.battery = battery
        seenCounts = momentCounts()
        observe()
    }

    /// Shows a hat on the pointer for a moment, as when the user picks one.
    func preview(_ hat: Hat) {
        startFlash(hat, seconds: Self.previewSeconds)
    }

    // MARK: - Deciding

    /// Re-runs `update` whenever anything it read changes.
    private func observe() {
        withObservationTracking {
            update()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func update() {
        for (trigger, count) in momentCounts() where count != seenCounts[trigger] {
            seenCounts[trigger] = count
            if settings.isOn(trigger), let seconds = trigger.flashSeconds {
                startFlash(settings.hat(for: trigger), seconds: seconds)
            }
        }
        resting = restingHat()
        publish()
    }

    private func momentCounts() -> [Trigger: Int] {
        [.inputSource: inputSource.changes, .soundOutput: soundOutput.changes, .copied: clipboard.changes]
    }

    /// The hat for the states that last, by priority.
    private func restingHat() -> Hat? {
        // Every state is read here, whatever the outcome, so a change to any
        // of them is noticed.
        let states: [(Trigger, Bool)] = [
            (.heldKeys, keys.keysHeld),
            (.capsLock, keys.capsLockOn),
            (.mic, mic.isOn),
            (.lowBattery, battery.isLow),
            (.offline, network.isOffline),
        ]
        let chosen = settings.chosenHats
        let disabled = settings.disabled
        let always = settings.alwaysShowHat ? settings.alwaysHat : nil

        for (trigger, isActive) in states where isActive && !disabled.contains(trigger) {
            return chosen[trigger] ?? trigger.defaultHat
        }
        return always
    }

    private func startFlash(_ hat: Hat, seconds: Double) {
        if shown == hat { pulse += 1 }
        flash = hat
        flashTask?.cancel()
        flashTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            self.flash = nil
            self.flashTask = nil
            self.publish()
        }
        publish()
    }

    private func publish() {
        let next = flash ?? resting
        guard next != shown else { return }
        shown = next
        hat = next
    }
}
