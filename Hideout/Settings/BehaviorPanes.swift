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
        VStack(alignment: .leading, spacing: 26) {
            BrandSection(
                title: "Show Hideout",
                footer: Text(
                    state.hasNoSurface
                        ? "To get back here, open Hideout again from Applications or Spotlight."
                        : "The menu bar icon can end up behind the notch when the menu bar is full.")
            ) {
                Toggle("Menu bar", isOn: $state.showInMenuBar)
                    .disabled(state.hideEverywhere)
                Toggle(hasNotch ? "Around the notch" : "Pill at the top of the screen", isOn: $state.showInNotch)
                    .disabled(state.hideEverywhere)
                Toggle("Nowhere, use shortcuts only", isOn: $state.hideEverywhere)
            }
            BrandSection(footer: loginError.map { Text($0) }) {
                Toggle("Open Hideout when you log in", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in setLaunchAtLogin(on) }
            }
            BrandSection(
                footer: Text("Turns Hideout on before you share, or puts everything back when you're done.")
            ) {
                BrandRow(title: Text("Start Hideout")) {
                    KeyboardShortcuts.Recorder(for: .startHideout)
                }
            }
            Button("Quit Hideout") { NSApp.terminate(nil) }
                .buttonStyle(.brand)
        }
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
        VStack(alignment: .leading, spacing: 26) {
            BrandSection(title: "React when you share your screen in") {
                Toggle("Calls and meetings", isOn: $state.detectCalls)
                Toggle("Screen recordings", isOn: $state.detectRecordings)
            }
            BrandSection(
                title: "Detected on their own",
                footer: Text("For other apps, press Start Hideout before you share.")
            ) {
                BrandRow(title: Text("Google Meet and other sites")) {
                    Text("Chrome, Edge, Brave, Arc").foregroundStyle(Brand.mute)
                }
                BrandRow(title: Text("Zoom")) { Text("Screen or window").foregroundStyle(Brand.mute) }
                BrandRow(title: Text("Screen recording")) {
                    Text("QuickTime, Screenshot").foregroundStyle(Brand.mute)
                }
            }
        }
    }
}

struct QuietPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .center, spacing: 20) {
                GhostView(pose: .sleep)
                    .frame(width: 120, height: 96)
                Text("Do Not Disturb goes on when the share starts and off when it ends.")
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BrandSection(
                footer: Text(
                    "Hideout turns it off again when you stop sharing. If a Focus was already on, Hideout leaves it alone. With Share Across Devices on, your iPhone follows."
                )
            ) {
                Toggle("Turn on Do Not Disturb while sharing", isOn: $state.quietWhileSharing)
            }
            BrandSection {
                PermissionRow(permission: .focusShortcuts)
            }
        }
        .onAppear { state.permissions.beginWatching() }
        .onDisappear { state.permissions.endWatching() }
    }
}
