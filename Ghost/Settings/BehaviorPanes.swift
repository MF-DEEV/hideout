import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct GeneralPane: View {
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Toggle("Open Ghost when you log in", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }
                if let loginError {
                    Text(loginError)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                KeyboardShortcuts.Recorder("Go Ghost", name: .goGhost)
            } footer: {
                Text("Turns Ghost mode on before you share, or puts everything back when you're done.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginError = nil
        } catch {
            loginError = error.localizedDescription
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

struct DetectionPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        Form {
            Section {
                Toggle("Calls and meetings", isOn: $state.detectCalls)
                Toggle("Screen recordings", isOn: $state.detectRecordings)
            } header: {
                Text("React when you share your screen in")
            }
            Section {
                LabeledContent("Google Meet and other sites", value: "Chrome, Edge, Brave, Arc")
                LabeledContent("Zoom", value: "Screen or window")
                LabeledContent("Screen recording", value: "QuickTime, Screenshot")
            } header: {
                Text("Detected on their own")
            } footer: {
                Text("For other apps, press Go Ghost before you share.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct QuietPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        Form {
            Section {
                Toggle("Turn on Do Not Disturb while sharing", isOn: $state.quietWhileSharing)
            } footer: {
                Text(
                    "Ghost turns it off again when you stop sharing. If a Focus was already on, Ghost leaves it alone. With Share Across Devices on, your iPhone follows."
                )
                .foregroundStyle(.secondary)
            }
            Section {
                PermissionRow(permission: .focusShortcuts)
            }
        }
        .formStyle(.grouped)
        .onAppear { state.permissions.beginWatching() }
        .onDisappear { state.permissions.endWatching() }
    }
}
