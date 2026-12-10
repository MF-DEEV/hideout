import SwiftUI

struct MenuBarLabel: View {
    let isEnabled: Bool

    var body: some View {
        Image(systemName: isEnabled ? "eye.slash.fill" : "eye.slash")
            .accessibilityLabel(isEnabled ? "Ghost, on" : "Ghost, off")
    }
}

/// The window that drops down from the menu bar icon.
struct MenuBarContent: View {
    @Environment(AppState.self) private var state
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var state = state
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: state.isEnabled ? "eye.slash.circle.fill" : "eye.slash.circle")
                    .font(.system(size: 28))
                    .foregroundStyle(state.isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .symbolEffect(.bounce, value: reduceMotion ? false : state.isEnabled)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ghost").font(.headline)
                    Text(state.isEnabled ? "Ready for screen sharing" : "Paused")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Ghost", isOn: $state.isEnabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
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
