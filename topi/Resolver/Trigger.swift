/// The eight things Topi puts a hat on the pointer for.
nonisolated enum Trigger: String, CaseIterable, Identifiable, Sendable {
    case capsLock, inputSource, heldKeys, mic, soundOutput, copied, offline, lowBattery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .capsLock: "Caps Lock is on"
        case .inputSource: "Typing language changes"
        case .heldKeys: "⌘ ⌥ ⌃ or ⇧ is held down"
        case .mic: "Microphone is in use"
        case .soundOutput: "Sound output changes"
        case .copied: "Something is copied"
        case .offline: "Mac is offline"
        case .lowBattery: "Battery is low"
        }
    }

    var detail: String {
        switch self {
        case .capsLock: "Stays on the pointer for as long as Caps Lock is on."
        case .inputSource: "Shows for a moment when you switch keyboard language."
        case .heldKeys: "Shows while Command, Option, Control or Shift is held for longer than a quick tap."
        case .mic: "Stays on while any app is using a microphone."
        case .soundOutput: "Shows for a moment when sound moves to other speakers or headphones."
        case .copied: "Shows for a moment when something new is copied. Topi never reads what was copied."
        case .offline: "Stays on while the Mac has no network connection."
        case .lowBattery: "Stays on while the battery is at 20% or less and the Mac is not plugged in."
        }
    }

    var defaultHat: Hat {
        switch self {
        case .capsLock: .crown
        case .inputSource: .beret
        case .heldKeys: .wizard
        case .mic: .topHat
        case .soundOutput: .headphones
        case .copied: .partyHat
        case .offline: .hardHat
        case .lowBattery: .nightcap
        }
    }

    /// How long the hat stays for something that happens in a moment.
    /// Nil for a state, whose hat stays for as long as the state lasts.
    var flashSeconds: Double? {
        switch self {
        case .inputSource, .soundOutput: 1.8
        case .copied: 1.2
        case .capsLock, .heldKeys, .mic, .offline, .lowBattery: nil
        }
    }
}
