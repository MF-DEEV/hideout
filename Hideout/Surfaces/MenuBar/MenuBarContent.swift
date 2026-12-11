import KeyboardShortcuts
import SwiftUI

struct MenuBarLabel: View {
    let isEnabled: Bool
    let isSharing: Bool
    var isAlerting = false

    var body: some View {
        Image(nsImage: GhostIcon.image(look))
            .accessibilityLabel(label)
    }

    private var look: GhostIcon.Look {
        guard isEnabled else { return .off }
        if isAlerting { return .alert }
        return isSharing ? .sharing : .watching
    }

    private var label: LocalizedStringKey {
        guard isEnabled else { return "Hideout, off" }
        if isAlerting { return "Hideout, something private is on screen" }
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

extension GhostPose {
    /// The ghost that goes with Hideout's state: asleep when off, on the lookout while watching,
    /// a finger up while you share, alarmed when something private is in front.
    static func showing(_ status: HideoutStatus, alerting: Bool) -> GhostPose {
        if alerting, status != .off, status != .watching { return .alarm }
        switch status {
        case .off: return .sleep
        case .watching: return .detective
        case .manual, .sharing: return .shh
        case .holding: return .peek
        }
    }
}

/// The window that drops down from the menu bar icon.
struct MenuBarContent: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HideoutControls()
            Rectangle().fill(Brand.hairline).frame(height: 1)
            HideoutFooter()
        }
        .padding(16)
        .frame(width: 320)
        .background(Brand.ink)
        .brandSurface()
        .environment(\.controlActiveState, .key)
        .onAppear { state.permissions.refresh() }
    }
}

/// Status, the Hideout switch and the actions. Shared by the menu bar window and the notch.
struct HideoutControls: View {
    @Environment(AppState.self) private var state
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var state = state
        let status = HideoutStatus(isEnabled: state.isEnabled, session: state.monitor.session)
        let alerting = state.monitor.isSharing && state.watch.isAlerting
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                GhostView(pose: .showing(status, alerting: alerting))
                    .frame(width: 68, height: 56)
                    .id(GhostPose.showing(status, alerting: alerting))
                    .transition(reduceMotion ? .identity : .scale(scale: 0.6).combined(with: .opacity))
                VStack(alignment: .leading, spacing: 6) {
                    // The outlined wordmark from the logo, not typed text.
                    LogoMark(showsGhost: false)
                        .frame(height: 19)
                    Text(status.title)
                        .font(.callout)
                        .foregroundStyle(Brand.mute)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                }
                Spacer(minLength: 0)
                BrandSwitch(isOn: $state.isEnabled)
                    .accessibilityLabel(state.isEnabled ? "Turn Hideout off" : "Turn Hideout on")
                    .help(state.isEnabled ? "Turn Hideout off" : "Turn Hideout on")
            }
            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.7), value: status)

            if state.isEnabled {
                HideoutModeButton(isSharing: state.monitor.isSharing) {
                    Task { await state.toggleHideout() }
                }
                if alerting {
                    Label {
                        Text("Something private is in front")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(Brand.alert)
                }
                if state.monitor.isSharing {
                    CurtainButton()
                }
                if state.journal.value.focusTurnedOn {
                    Label("Do Not Disturb is on", systemImage: "moon")
                        .font(.callout)
                        .foregroundStyle(Brand.mute)
                }
            }

            if missingCount > 0 {
                Button {
                    AppWindows.show(.onboarding, state: state)
                } label: {
                    Label {
                        Text(missingCount == 1 ? "1 permission missing" : "\(missingCount) permissions missing")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                }
                .buttonStyle(BrandButtonStyle(kind: .outline, fullWidth: true))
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
        .buttonStyle(.brandPlain)
    }
}

private struct HideoutModeButton: View {
    let isSharing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(isSharing ? "Done Sharing" : "Start Hideout")
                Spacer()
                if let shortcut = KeyboardShortcuts.getShortcut(for: .startHideout) {
                    KeyCaps(shortcut: shortcut.description)
                }
            }
        }
        .buttonStyle(BrandButtonStyle(kind: .solid, fullWidth: true))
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
            }
            .buttonStyle(BrandButtonStyle(kind: .outline, fullWidth: true))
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
                        KeyCaps(shortcut: shortcut.description)
                            .foregroundStyle(Brand.mute)
                    }
                }
            }
            .buttonStyle(BrandButtonStyle(kind: .outline, fullWidth: true))
            .help("Hide the apps on your private list, except the one you're sharing from")
        }
    }
}
