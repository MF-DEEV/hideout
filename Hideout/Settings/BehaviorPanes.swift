import AppKit
import KeyboardShortcuts
import ServiceManagement
import SwiftUI

struct GeneralPane: View {
    @Environment(AppState.self) private var state
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        @Bindable var state = state
        Form {
            Section {
                Toggle("Menu bar", isOn: $state.showInMenuBar)
                    .disabled(state.hideEverywhere)
                Toggle(hasNotch ? "Around the notch" : "Pill at the top of the screen", isOn: $state.showInNotch)
                    .disabled(state.hideEverywhere)
                Toggle("Nowhere, use shortcuts only", isOn: $state.hideEverywhere)
            } header: {
                Text("Show Hideout")
            } footer: {
                Text(
                    state.hasNoSurface
                        ? "To get back here, open Hideout again from Applications or Spotlight."
                        : "The menu bar icon can end up behind the notch when the menu bar is full."
                )
                .foregroundStyle(.secondary)
            }
            Section {
                Toggle("Open Hideout when you log in", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }
                if let loginError {
                    Text(loginError)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                KeyboardShortcuts.Recorder("Start Hideout", name: .startHideout)
            } footer: {
                Text("Turns Hideout on before you share, or puts everything back when you're done.")
                    .foregroundStyle(.secondary)
            }
            Section {
                HStack {
                    Spacer()
                    Button("Quit Hideout") { NSApp.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var hasNotch: Bool {
        NSScreen.screens.contains { $0.safeAreaInsets.top > 0 }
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
                Text("For other apps, press Start Hideout before you share.")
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
                    "Hideout turns it off again when you stop sharing. If a Focus was already on, Hideout leaves it alone. With Share Across Devices on, your iPhone follows."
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
