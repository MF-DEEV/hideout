import SwiftUI

enum SettingsPane: String, CaseIterable, Identifiable, Hashable {
    case general
    case detection
    case quiet
    case curtain
    case watch
    case permissions
    case about

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .general: "General"
        case .detection: "Detection"
        case .quiet: "Quiet"
        case .curtain: "Curtain"
        case .watch: "Watch"
        case .permissions: "Permissions"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .detection: "dot.radiowaves.left.and.right"
        case .quiet: "moon"
        case .curtain: "eye.slash"
        case .watch: "exclamationmark.triangle"
        case .permissions: "hand.raised"
        case .about: "info.circle"
        }
    }

    /// What the pane will hold, shown until it gets real settings.
    var upcoming: LocalizedStringKey? {
        switch self {
        case .curtain: "The apps Ghost hides when you ask it to."
        case .watch: "What Ghost warns you about while you share."
        case .general, .detection, .quiet, .permissions, .about: nil
        }
    }
}
