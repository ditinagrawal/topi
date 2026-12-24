import CoreAudio
import Observation

/// Whether any microphone is in use, by any app.
///
/// Reads CoreAudio's "is running somewhere" flag on every device that has
/// input streams. That needs no microphone permission. Entirely event-driven:
/// one listener per input device, plus one on the device list for hot-plugging.
@Observable
final class MicDetector {
    private(set) var isOn = false

    /// The mic must stay off this long before the hat leaves, so a brief
    /// drop while audio routes change does not flicker it.
    private static let offDelay = Duration.milliseconds(300)

    @ObservationIgnored private var listeners: [AudioDeviceID: AudioObjectPropertyListenerBlock] = [:]
    @ObservationIgnored private var deviceListListener: AudioObjectPropertyListenerBlock?
    @ObservationIgnored private var offTask: Task<Void, Never>?

    private static let system = AudioObjectID(kAudioObjectSystemObject)

    init() {
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.syncDevices() }
        }
        var address = Self.address(kAudioHardwarePropertyDevices)
        if AudioObjectAddPropertyListenerBlock(Self.system, &address, DispatchQueue.main, block) == noErr {
            deviceListListener = block
        }
        syncDevices()
    }

    /// Listens to exactly the input devices that exist now, then re-reads the state.
    private func syncDevices() {
        let inputs = Set(Self.devices().filter(Self.hasInputStreams))
        var runningAddress = Self.address(kAudioDevicePropertyDeviceIsRunningSomewhere)

        for (device, block) in listeners where !inputs.contains(device) {
            // Fails harmlessly when the device is already gone.
            AudioObjectRemovePropertyListenerBlock(device, &runningAddress, DispatchQueue.main, block)
            listeners[device] = nil
        }
        for device in inputs where listeners[device] == nil {
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            if AudioObjectAddPropertyListenerBlock(device, &runningAddress, DispatchQueue.main, block) == noErr {
                listeners[device] = block
            }
        }
        refresh()
    }

    private func refresh() {
        let running = listeners.keys.contains(where: Self.isRunningSomewhere)
        if running {
            offTask?.cancel()
            offTask = nil
            if !isOn { isOn = true }
        } else if isOn, offTask == nil {
            offTask = Task { [weak self] in
                try? await Task.sleep(for: Self.offDelay)
                guard !Task.isCancelled, let self else { return }
                self.offTask = nil
                self.isOn = false
            }
        }
    }

    // MARK: - CoreAudio

    private static func address(_ selector: AudioObjectPropertySelector,
                                scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private static func devices() -> [AudioDeviceID] {
        var address = address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var devices = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &devices) == noErr else { return [] }
        return Array(devices.prefix(Int(size) / MemoryLayout<AudioDeviceID>.size))
    }

    private static func hasInputStreams(_ device: AudioDeviceID) -> Bool {
        var address = address(kAudioDevicePropertyStreams, scope: kAudioObjectPropertyScopeInput)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func isRunningSomewhere(_ device: AudioDeviceID) -> Bool {
        var address = address(kAudioDevicePropertyDeviceIsRunningSomewhere)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(device, &address, 0, nil, &size, &running) == noErr && running != 0
    }
}
