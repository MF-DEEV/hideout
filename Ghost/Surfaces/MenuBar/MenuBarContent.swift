import KeyboardShortcuts
import SwiftUI

struct MenuBarLabel: View {
    let isEnabled: Bool
    let isSharing: Bool

    var body: some View {
        Image(systemName: symbol)
            .accessibilityLabel(label)
    }

    private var symbol: String {
        guard isEnabled else { return "eye" }
        return isSharing ? "eye.slash.fill" : "eye.slash"
    }

    private var label: LocalizedStringKey {
        guard isEnabled else { return "Ghost, off" }
        return isSharing ? "Ghost, sharing" : "Ghost, on"
    }
}

/// Status line for the current state. While sharing it never names the app: until Teams is
/// checked (M6), Ghost's own windows don't show what's being shared.
enum GhostStatus: Equatable {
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
        case .manual: "Ghost mode is on"
        case .sharing: "You're sharing your screen"
        case .holding: "Sharing seems paused"
        }
    }
}

/// The window that drops down from the menu bar icon.
struct MenuBarContent: View {
    @Environment(AppState.self) private var state
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var state = state
        let status = GhostStatus(isEnabled: state.isEnabled, session: state.monitor.session)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: state.monitor.isSharing ? "eye.slash.circle.fill" : "eye.slash.circle")
                    .font(.system(size: 28))
                    .foregroundStyle(state.isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .symbolEffect(.bounce, value: reduceMotion ? false : state.monitor.isSharing)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ghost").font(.headline)
                    Text(status.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Ghost", isOn: $state.isEnabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }

            if state.isEnabled {
                GhostModeButton(isSharing: state.monitor.isSharing) {
                    Task { await state.toggleGhostMode() }
                }
                if state.journal.value.focusTurnedOn {
                    Label("Do Not Disturb is on", systemImage: "moon.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            if missingCount > 0 {
                Button {
                    openWindow.bringUp(WindowID.onboarding)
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

            Divider()

            HStack {
                Button("Settings…") { openWindow.bringUp(WindowID.settings) }
                    .keyboardShortcut(",")
                Spacer()
                Button("Quit Ghost") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding(16)
        .frame(width: 300)
        .environment(\.controlActiveState, .key)
        .onAppear { state.permissions.refresh() }
    }

    private var missingCount: Int {
        Permission.allCases.filter {
            let status = state.permissions.status(of: $0)
            return status == .missing || status == .needsRelaunch
        }.count
    }
}

private struct GhostModeButton: View {
    let isSharing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(isSharing ? "Done Sharing" : "Go Ghost")
                    .fontWeight(.medium)
                Spacer()
                if let shortcut = KeyboardShortcuts.getShortcut(for: .goGhost) {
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
