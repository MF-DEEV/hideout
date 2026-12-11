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
        case .focusShortcuts: "moon"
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
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: permission.symbol)
                .font(.system(size: 18))
                .frame(width: 40, height: 40)
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Brand.paper, lineWidth: Brand.line)
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title)
                    .font(.body.weight(.semibold))
                Text(status == .needsRelaunch ? "macOS turns this on after Hideout restarts." : permission.reason)
                    .font(.callout)
                    .foregroundStyle(Brand.mute)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            StatusControl(permission: permission, status: status)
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
            } icon: {
                Image(systemName: "checkmark.circle")
            }
            .font(.callout.weight(.medium))
            .foregroundStyle(Brand.paper)
            .contentTransition(.symbolEffect(.replace))
        case .needsRelaunch:
            Button("Restart Hideout") { state.permissions.relaunch() }
                .buttonStyle(BrandButtonStyle(kind: .solid, compact: true))
        case .missing:
            Button(permission.actionTitle) { state.permissions.request(permission) }
                .buttonStyle(BrandButtonStyle(kind: .outline, compact: true))
        case .unknown:
            ProgressView()
                .controlSize(.small)
                .accessibilityLabel("Checking")
        }
    }
}
