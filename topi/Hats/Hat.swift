/// Every hat the pointer can wear. The raw value is what gets saved in settings.
nonisolated enum Hat: String, CaseIterable, Identifiable, Sendable {
    case crown, beret, wizard, topHat, headphones, partyHat, hardHat, nightcap
    case beanie, cap, cowboy, chef, graduation, viking

    var id: String { rawValue }

    var name: String {
        switch self {
        case .crown: "Crown"
        case .beret: "Beret"
        case .wizard: "Wizard hat"
        case .topHat: "Top hat"
        case .headphones: "Headphones"
        case .partyHat: "Party hat"
        case .hardHat: "Hard hat"
        case .nightcap: "Nightcap"
        case .beanie: "Beanie"
        case .cap: "Cap"
        case .cowboy: "Cowboy hat"
        case .chef: "Chef's hat"
        case .graduation: "Graduation cap"
        case .viking: "Viking helmet"
        }
    }
}
