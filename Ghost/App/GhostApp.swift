import AppKit
import ApplicationServices
import KeyboardShortcuts
import SwiftUI

enum WindowID {
    static let settings = "settings"
    static let onboarding = "onboarding"
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !AppState.isRunningTests else { return }
        // A hung app must not stall a detection tick for the default 6 s.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)
        state.launch()
        KeyboardShortcuts.onKeyUp(for: .goGhost) { [state] in
            Task { await state.toggleGhostMode() }
        }
        KeyboardShortcuts.onKeyUp(for: .hidePrivateApps) { [state] in
            Task { await state.hidePrivateApps() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard !AppState.isRunningTests else { return }
        state.monitor.restoreForQuit()
    }
}

@main
struct GhostApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    private var state: AppState { delegate.state }

    var body: some Scene {
        MenuBarExtra {
            MenuBarContent()
                .environment(state)
                .privateWindow()
        } label: {
            MenuBarLabel(
                isEnabled: state.isEnabled, isSharing: state.monitor.isSharing,
                isAlerting: state.monitor.isSharing && state.watch.isAlerting)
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
    /// Opens one of Ghost's windows and brings Ghost to the front.
    @MainActor
    func bringUp(_ id: String) {
        callAsFunction(id: id)
        WindowFront.raise(id)
    }
}

@MainActor
enum WindowFront {
    /// Ghost has no Dock icon, so its windows can open behind the frontmost app, both at
    /// launch and from the menu bar (seen on macOS 26.6.2). Order the window up by hand
    /// once SwiftUI has made it.
    static func raise(_ id: String) {
        NSApp.activate()
        DispatchQueue.main.async {
            guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix(id) == true }) else {
                return
            }
            window.orderFrontRegardless()
            window.makeKey()
            NSApp.activate()
        }
    }
}
