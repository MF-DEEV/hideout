import SwiftUI

/// Settings laid out like System Settings: a sidebar of panes and a grouped form.
struct SettingsView: View {
    @State private var selection: SettingsPane? = .general

    var body: some View {
        NavigationSplitView {
            List(SettingsPane.allCases, selection: $selection) { pane in
                Label(pane.title, systemImage: pane.symbol)
                    .tag(pane)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            if let pane = selection {
                SettingsPaneView(pane: pane)
                    .navigationTitle(pane.title)
            }
        }
        .frame(minWidth: 640, minHeight: 420)
    }
}

private struct SettingsPaneView: View {
    let pane: SettingsPane

    var body: some View {
        switch pane {
        case .general:
            GeneralPane()
        case .detection:
            DetectionPane()
        case .quiet:
            QuietPane()
        case .curtain:
            CurtainPane()
        case .watch:
            WatchPane()
        case .permissions:
            PermissionsPane()
        case .about:
            AboutPane()
        default:
            ContentUnavailableView {
                Label(pane.title, systemImage: pane.symbol)
            } description: {
                if let upcoming = pane.upcoming {
                    Text(upcoming)
                }
                Text("Coming in a later version.")
            }
        }
    }
}

private struct PermissionsPane: View {
    @Environment(AppState.self) private var state
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Form {
            Section {
                ForEach(Permission.allCases) { PermissionRow(permission: $0) }
            } footer: {
                Text("Without Screen Recording, Ghost can still hide whole apps, and you can start it by hand.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Button("Show Setup Again…") { openWindow.bringUp(WindowID.onboarding) }
            }
        }
        .formStyle(.grouped)
        .onAppear { state.permissions.beginWatching() }
        .onDisappear { state.permissions.endWatching() }
    }
}

private struct AboutPane: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("Version", value: version)
                LabeledContent("License", value: "MIT")
            } footer: {
                Text("Ghost is free and open source. It sends nothing anywhere.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
