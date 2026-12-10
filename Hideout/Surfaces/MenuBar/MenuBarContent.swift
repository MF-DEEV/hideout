import KeyboardShortcuts
import SwiftUI

struct MenuBarLabel: View {
    let isEnabled: Bool
    let isSharing: Bool
    var isAlerting = false

    var body: some View {
        if isAlerting, let alert = Self.alertImage {
            // Menu bar images are drawn as templates (one color). The warning needs red, so it's
            // a non-template image.
            Image(nsImage: alert)
                .accessibilityLabel("Hideout, something private is on screen")
        } else {
            Image(systemName: symbol)
                .accessibilityLabel(label)
        }
    }

    private static let alertImage: NSImage? = {
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(.init(paletteColors: [.white, .systemRed]))
        let image = NSImage(
            systemSymbolName: "eye.trianglebadge.exclamationmark.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        image?.isTemplate = false
        return image
    }()

    private var symbol: String {
        guard isEnabled else { return "eye" }
        return isSharing ? "eye.slash.fill" : "eye.slash"
    }

    private var label: LocalizedStringKey {
        guard isEnabled else { return "Hideout, off" }
        return isSharing ? "Hideout, sharing" : "Hideout, on"
    }
}

/// Status line for the current state. While sharing it never names the app: until Teams is
/// checked (M6), Hideout's own windows don't show what's being shared.
enum HideoutStatus: Equatable {
    case off
    case watching
    case manual
    case sharing
    case holding

    init(isEnabled: Bool, session: SharingSession) {
        if !isEnabled {
            self = .off
        } else if !session.isSharing {
            self = .watching
        } else if session.isHolding {
            self = .holding
        } else if session.sources.isEmpty {
            self = .manual
        } else {
            self = .sharing
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .off: "Off"
        case .watching: "Watching for sharing"
        case .manual: "Hideout is on"
        case .sharing: "You're sharing your screen"
        case .holding: "Sharing seems paused"
        }
    }
}

/// The window that drops down from the menu bar icon.
struct MenuBarContent: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HideoutControls()
            Divider()
            HideoutFooter()
        }
        .padding(16)
        .frame(width: 300)
        .environment(\.controlActiveState, .key)
        .onAppear { state.permissions.refresh() }
    }
}

/// Status, the Hideout switch and the actions. Shared by the menu bar window and the notch.
struct HideoutControls: View {
    /// The notch shows a power button instead of the switch.
    var usesPowerButton = false
    @Environment(AppState.self) private var state
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var state = state
        let status = HideoutStatus(isEnabled: state.isEnabled, session: state.monitor.session)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: state.monitor.isSharing ? "eye.slash.circle.fill" : "eye.slash.circle")
                    .font(.system(size: 28))
                    .foregroundStyle(state.isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .symbolEffect(.bounce, value: reduceMotion ? false : state.monitor.isSharing)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hideout").font(.headline)
                    Text(status.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if usesPowerButton {
                    Button {
                        state.isEnabled.toggle()
                    } label: {
                        Image(systemName: "power")
                            .foregroundStyle(state.isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel(state.isEnabled ? "Turn Hideout off" : "Turn Hideout on")
                    .help(state.isEnabled ? "Turn Hideout off" : "Turn Hideout on")
                } else {
                    Toggle("Hideout", isOn: $state.isEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }
            }

            if state.isEnabled {
                HideoutModeButton(isSharing: state.monitor.isSharing) {
                    Task { await state.toggleHideout() }
                }
                if state.monitor.isSharing, state.watch.isAlerting {
                    Label {
                        Text("Something private is in front")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                    .font(.callout)
                }
                if state.monitor.isSharing {
                    CurtainButton()
                }
                if state.journal.value.focusTurnedOn {
                    Label("Do Not Disturb is on", systemImage: "moon.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            if missingCount > 0 {
                Button {
                    AppWindows.show(.onboarding, state: state)
                } label: {
                    Label {
                        Text(missingCount == 1 ? "1 permission missing" : "\(missingCount) permissions missing")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.glass)
            }
        }
    }

    private var missingCount: Int {
        Permission.allCases.filter {
            let status = state.permissions.status(of: $0)
            return status == .missing || status == .needsRelaunch
        }.count
    }
}

struct HideoutFooter: View {
    @Environment(AppState.self) private var state

    var body: some View {
        HStack {
            Button("Settings…") { AppWindows.show(.settings, state: state) }
                .keyboardShortcut(",")
            Spacer()
            Button("Quit Hideout") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}

private struct HideoutModeButton: View {
    let isSharing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(isSharing ? "Done Sharing" : "Start Hideout")
                    .fontWeight(.medium)
                Spacer()
                if let shortcut = KeyboardShortcuts.getShortcut(for: .startHideout) {
                    Text(shortcut.description)
                        .opacity(0.8)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .help(isSharing ? "Put everything back now" : "Get ready before you share")
    }
}

/// "Hide Private Apps (3)" while sharing, or "Show Hidden Apps" once they're hidden.
/// Shows a count, never names.
private struct CurtainButton: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let curtain = state.curtain
        if curtain.isDrawn {
            Button {
                curtain.restore()
            } label: {
                Label("Show Hidden Apps", systemImage: "eye")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.glass)
            .help("Bring back what Hideout hid")
        } else {
            let count = curtain.hideableAppCount(protecting: state.monitor.sharingPIDs)
            Button {
                Task { await state.hidePrivateApps() }
            } label: {
                HStack {
                    Label(count == 0 ? "Hide Private Apps" : "Hide Private Apps (\(count))", systemImage: "eye.slash")
                    Spacer()
                    if let shortcut = KeyboardShortcuts.getShortcut(for: .hidePrivateApps) {
                        Text(shortcut.description).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.glass)
            .help("Hide the apps on your private list, except the one you're sharing from")
        }
    }
}
