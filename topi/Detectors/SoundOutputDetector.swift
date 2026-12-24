import CoreAudio
import Observation

/// Counts switches of the default sound output, such as speakers to AirPods.
///
/// One CoreAudio listener on the system's default output device. No permission.
@Observable
final class SoundOutputDetector {
    /// Goes up by one each time sound starts coming out of a different device.
    private(set) var changes = 0

    @ObservationIgnored private var currentDevice: AudioDeviceID
    @ObservationIgnored private var listener: AudioObjectPropertyListenerBlock?

    private static let system = AudioObjectID(kAudioObjectSystemObject)

    init() {
        currentDevice = Self.defaultOutputDevice()
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.outputChanged() }
        }
        var address = Self.address
        if AudioObjectAddPropertyListenerBlock(Self.system, &address, DispatchQueue.main, block) == noErr {
            listener = block
        }
    }

    private func outputChanged() {
        let device = Self.defaultOutputDevice()
        guard device != currentDevice else { return }
        currentDevice = device
        changes += 1
    }

    private static var address: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                   mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func defaultOutputDevice() -> AudioDeviceID {
        var address = address
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        AudioObjectGetPropertyData(system, &address, 0, nil, &size, &device)
        return device
    }
}
