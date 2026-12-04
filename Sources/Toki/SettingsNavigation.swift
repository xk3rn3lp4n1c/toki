import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case timer
    case pets
    case background
    case sound

    var id: String { rawValue }

    var title: String {
        switch self {
        case .timer: return "Timer"
        case .pets: return "Pets"
        case .background: return "Style"
        case .sound: return "Sound"
        }
    }

    var symbol: String {
        switch self {
        case .timer: return "timer"
        case .pets: return "pawprint.fill"
        case .background: return "photo.fill"
        case .sound: return "speaker.wave.2.fill"
        }
    }
}

@MainActor
final class SettingsTabState: ObservableObject {
    static let shared = SettingsTabState()

    @Published var selected: SettingsTab = .timer

    private init() {}
}
