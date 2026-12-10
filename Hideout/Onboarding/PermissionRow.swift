import SwiftUI

extension Permission {
    var title: LocalizedStringKey {
        switch self {
        case .screenRecording: "Screen Recording"
        case .accessibility: "Accessibility"
        case .focusShortcuts: "Focus shortcuts"
        }
    }

    var reason: LocalizedStringKey {
        switch self {
        case .screenRecording:
            "Hideout reads window names to notice when a call app starts sharing your screen."
        case .accessibility:
            "Hideout uses it to minimize private windows and to see when a browser tab is shared."
        case .focusShortcuts:
            "Two shortcuts that turn Do Not Disturb on and off. Apps can't switch Focus any other way."
        }
    }

    var symbol: String {
        switch self {
        case .screenRecording: "rectangle.dashed.badge.record"
        case .accessibility: "accessibility"
        case .focusShortcuts: "moon.fill"
        }
    }

    var actionTitle: LocalizedStringKey {
        switch self {
        case .screenRecording, .accessibility: "Allow…"
        case .focusShortcuts: "Add Shortcuts…"
        }
    }
}

/// One permission with its reason, its status and the button that fixes it.
struct PermissionRow: View {
    @Environment(AppState.self) private var state
    let permission: Permission

    var body: some View {
        let status = state.permissions.status(of: permission)
        LabeledContent {
            StatusControl(permission: permission, status: status)
        } label: {
            Label {
                Text(permission.title)
                Text(status == .needsRelaunch ? "macOS turns this on after Hideout restarts." : permission.reason)
            } icon: {
                Image(systemName: permission.symbol)
                    .foregroundStyle(.tint)
                    .frame(width: 22)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct StatusControl: View {
    @Environment(AppState.self) private var state
    let permission: Permission
    let status: PermissionStatus

    var body: some View {
        switch status {
        case .granted:
            Label {
                Text(permission == .focusShortcuts ? "Installed" : "Allowed")
                    .foregroundStyle(.secondary)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            .contentTransition(.symbolEffect(.replace))
        case .needsRelaunch:
            Button("Restart Hideout") { state.permissions.relaunch() }
        case .missing:
            Button(permission.actionTitle) { state.permissions.request(permission) }
        case .unknown:
            ProgressView()
                .controlSize(.small)
                .accessibilityLabel("Checking")
        }
    }
}
