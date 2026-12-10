import AppKit
import SwiftUI

enum WindowID {
    static let settings = "settings"
    static let onboarding = "onboarding"
}

@main
struct GhostApp: App {
    @State private var state = AppState()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent()
                .environment(state)
                .privateWindow()
        } label: {
            MenuBarLabel(isEnabled: state.isEnabled)
        }
        .menuBarExtraStyle(.window)

        Window("Ghost Settings", id: WindowID.settings) {
            SettingsView()
                .environment(state)
                .privateWindow()
        }
        .defaultLaunchBehavior(.suppressed)
        .defaultSize(width: 720, height: 480)

        Window("Welcome to Ghost", id: WindowID.onboarding) {
            OnboardingView()
                .environment(state)
                .privateWindow()
        }
        .defaultLaunchBehavior(showsOnboardingAtLaunch ? .presented : .suppressed)
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
    }

    private var showsOnboardingAtLaunch: Bool {
        !AppState.isRunningTests && !state.finishedOnboarding
    }
}

extension OpenWindowAction {
    /// Opens one of Ghost's windows and brings Ghost to the front. Ghost has no Dock icon,
    /// so without the activation the window can open behind the frontmost app.
    @MainActor
    func bringUp(_ id: String) {
        callAsFunction(id: id)
        NSApp.activate()
    }
}
