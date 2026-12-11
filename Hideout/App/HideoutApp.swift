import AppKit
import ApplicationServices
import KeyboardShortcuts
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hideout has one look, dark, whatever the system's appearance (DECISIONS.md, 2026-12-11).
        NSApp.appearance = NSAppearance(named: .darkAqua)
        guard !AppState.isRunningTests else { return }
        // A hung app must not stall a detection tick for the default 6 s.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)
        state.launch()
        KeyboardShortcuts.onKeyUp(for: .startHideout) { [state] in
            Task { await state.toggleHideout() }
        }
        KeyboardShortcuts.onKeyUp(for: .hidePrivateApps) { [state] in
            Task { await state.hidePrivateApps() }
        }
        if !state.finishedOnboarding {
            AppWindows.show(.onboarding, state: state)
        }
    }

    /// Opening Hideout again from Finder or Spotlight shows Settings. With no surface at all,
    /// that's the only way in.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        AppWindows.show(.settings, state: state)
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard !AppState.isRunningTests else { return }
        state.monitor.restoreForQuit()
    }
}

@main
struct HideoutApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    init() {
        Brand.registerFonts()
    }

    var body: some Scene {
        @Bindable var state = delegate.state
        MenuBarExtra(isInserted: $state.menuBarInserted) {
            MenuBarContent()
                .environment(state)
                .privateWindow()
        } label: {
            MenuBarLabel(
                isEnabled: state.isEnabled, isSharing: state.monitor.isSharing,
                isAlerting: state.monitor.isSharing && state.watch.isAlerting)
        }
        .menuBarExtraStyle(.window)
    }
}
