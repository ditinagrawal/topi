import Foundation
import IOKit.ps
import Observation

/// Whether the battery is low and the Mac is not plugged in.
///
/// Reads the power sources through IOKit and is told about changes by a
/// run-loop source. No permission. A Mac without a battery is never low.
@Observable
final class BatteryDetector {
    private(set) var isLow = false

    /// Percent at or below which the battery counts as low.
    static let threshold = 20

    @ObservationIgnored private var runLoopSource: CFRunLoopSource?

    init() {
        let context = Unmanaged.passUnretained(self).toOpaque()
        if let source = IOPSNotificationCreateRunLoopSource(Self.powerSourceChanged, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = source
        }
        refresh()
    }

    /// Called by IOKit on the main run loop.
    private nonisolated static let powerSourceChanged: IOPowerSourceCallbackType = { context in
        guard let context else { return }
        let address = UInt(bitPattern: context)
        MainActor.assumeIsolated {
            guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
            Unmanaged<BatteryDetector>.fromOpaque(pointer).takeUnretainedValue().refresh()
        }
    }

    private func refresh() {
        let low = Self.isOnLowBattery()
        if low != isLow { isLow = low }
    }

    private static func isOnLowBattery() -> Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return false }

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  description[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  description[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue,
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int, maximum > 0
            else { continue }
            if current * 100 / maximum <= threshold { return true }
        }
        return false
    }
}
