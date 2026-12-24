import Foundation
import Observation

nonisolated enum HatSize: String, CaseIterable, Identifiable, Sendable {
    case small, medium, large

    var id: String { rawValue }

    /// Side of the square the hat is drawn in, in points.
    var points: CGFloat {
        switch self {
        case .small: 14
        case .medium: 18
        case .large: 22
        }
    }

    var label: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }
}

/// Everything the user can change, saved in the app's preferences.
@Observable
final class TopiSettings {
    /// Triggers the user switched off. Storing these, not the ones that are
    /// on, means a trigger added in a later version starts switched on.
    private(set) var disabled: Set<Trigger>
    /// Only the hats the user picked; the rest use the trigger's default.
    private(set) var chosenHats: [Trigger: Hat]
    /// Wear a hat even when nothing is going on.
    var alwaysShowHat: Bool { didSet { defaults.set(alwaysShowHat, forKey: Key.alwaysShowHat) } }
    var alwaysHat: Hat { didSet { defaults.set(alwaysHat.rawValue, forKey: Key.alwaysHat) } }
    var hatSize: HatSize { didSet { defaults.set(hatSize.rawValue, forKey: Key.hatSize) } }

    @ObservationIgnored private let defaults: UserDefaults

    private enum Key {
        static let disabled = "disabledTriggers"
        static let hats = "hats"
        static let alwaysShowHat = "alwaysShowHat"
        static let alwaysHat = "alwaysHat"
        static let hatSize = "hatSize"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        disabled = Set((defaults.stringArray(forKey: Key.disabled) ?? []).compactMap(Trigger.init(rawValue:)))
        let saved = defaults.dictionary(forKey: Key.hats) as? [String: String] ?? [:]
        chosenHats = Dictionary(uniqueKeysWithValues: saved.compactMap { key, value in
            guard let trigger = Trigger(rawValue: key), let hat = Hat(rawValue: value) else { return nil }
            return (trigger, hat)
        })
        alwaysShowHat = defaults.bool(forKey: Key.alwaysShowHat)
        alwaysHat = defaults.string(forKey: Key.alwaysHat).flatMap(Hat.init(rawValue:)) ?? .cap
        hatSize = defaults.string(forKey: Key.hatSize).flatMap(HatSize.init(rawValue:)) ?? .medium
    }

    func isOn(_ trigger: Trigger) -> Bool { !disabled.contains(trigger) }

    func setOn(_ on: Bool, for trigger: Trigger) {
        if on { disabled.remove(trigger) } else { disabled.insert(trigger) }
        defaults.set(disabled.map(\.rawValue).sorted(), forKey: Key.disabled)
    }

    func hat(for trigger: Trigger) -> Hat { chosenHats[trigger] ?? trigger.defaultHat }

    func setHat(_ hat: Hat, for trigger: Trigger) {
        chosenHats[trigger] = hat
        defaults.set(Dictionary(uniqueKeysWithValues: chosenHats.map { ($0.key.rawValue, $0.value.rawValue) }),
                     forKey: Key.hats)
    }
}
