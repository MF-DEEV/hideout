import AppKit
import SwiftUI

/// Hideout's two real windows, Settings and Setup. They're AppKit windows hosting SwiftUI, so any
/// surface (the menu bar, the notch, a reopen with no surface at all) can open them.
@MainActor
enum AppWindows {
    enum Kind: String {
        case settings
        case onboarding
    }

    private static var open: [Kind: NSWindow] = [:]
    private static var closeObservers: [Kind: NSObjectProtocol] = [:]

    static func show(_ kind: Kind, state: AppState) {
        let window = open[kind] ?? make(kind, state: state)
        open[kind] = window
        if window.isMiniaturized { window.deminiaturize(nil) }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // An accessory app isn't always allowed to come forward (seen on macOS 26.6.2).
        window.orderFrontRegardless()
    }

    static func close(_ kind: Kind) {
        open[kind]?.close()
    }

    static func isOpen(_ kind: Kind) -> Bool { open[kind]?.isVisible == true }

    private static func make(_ kind: Kind, state: AppState) -> NSWindow {
        let window: NSWindow
        switch kind {
        case .settings:
            let controller = NSHostingController(rootView: SettingsView().environment(state))
            window = NSWindow(contentViewController: controller)
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.title = String(localized: "Hideout Settings")
            // The drawn sidebar runs up under the traffic lights; no title bar of its own.
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.setContentSize(NSSize(width: 760, height: 540))
            // Reopen where the user left it; center only the first time.
            if !window.setFrameUsingName("HideoutSettings") { window.center() }
            window.setFrameAutosaveName("HideoutSettings")
        case .onboarding:
            let controller = NSHostingController(rootView: OnboardingView().environment(state))
            controller.sizingOptions = .preferredContentSize
            window = NSWindow(contentViewController: controller)
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.title = String(localized: "Welcome to Hideout")
            window.center()
        }
        window.isReleasedWhenClosed = false
        // Hideout is always dark, on the logo's ink.
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = Brand.nsInk
        window.sharingType = CapturePolicy.sharingType
        closeObservers[kind] = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                // Dropping the hosting controller ends the SwiftUI view, so its onDisappear runs.
                open[kind]?.contentViewController = nil
                open[kind] = nil
                if let observer = closeObservers.removeValue(forKey: kind) {
                    NotificationCenter.default.removeObserver(observer)
                }
            }
        }
        return window
    }
}
