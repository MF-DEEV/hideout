import AppKit
import Foundation
import SwiftUI
import Testing

@testable import Hideout

@MainActor
@Suite(.serialized)
/// Regression tests for the notch and Settings windows. These open real windows briefly.
struct WindowRegressionTests {
    private func state() -> AppState {
        let name = "ghost-review-\(UUID().uuidString)"
        let journal = JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory.appendingPathComponent("\(name)/journal.json")))
        return AppState(defaults: UserDefaults(suiteName: name)!, journal: journal, signatures: [])
    }

    private func spin(_ seconds: Double = 0.5) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    /// Closing Setup with the red button must count as "later" via onDisappear.
    @Test func closingSetupWindowRecordsLater() {
        let s = state()
        #expect(!s.finishedOnboarding)
        AppWindows.show(.onboarding, state: s)
        spin()
        #expect(AppWindows.isOpen(.onboarding))
        AppWindows.close(.onboarding)
        spin()
        #expect(!AppWindows.isOpen(.onboarding))
        #expect(s.finishedOnboarding)
    }

    /// Settings can be reopened after closing, and the new window is a fresh one.
    @Test func settingsReopensAfterClose() {
        let s = state()
        AppWindows.show(.settings, state: s)
        spin(0.3)
        let first = NSApp.windows.first { $0.title == "Hideout Settings" && $0.isVisible }
        AppWindows.close(.settings)
        spin(0.3)
        AppWindows.show(.settings, state: s)
        spin(0.3)
        #expect(AppWindows.isOpen(.settings))
        let second = NSApp.windows.first { $0.title == "Hideout Settings" && $0.isVisible }
        #expect(second != nil)
        #expect(first !== second)
        AppWindows.close(.settings)
        spin(0.3)
    }

    /// A click on the notch panel must not make it the key window, or keystrokes and key
    /// equivalents (⌘Q, ⌘,) would go to Hideout instead of the app being shared.
    @Test func clickingTheNotchPanelDoesNotTakeFocus() {
        let panel = NotchPanel(contentRect: CGRect(x: 200, y: 200, width: 200, height: 100))
        panel.contentView = NSHostingView(rootView: Button("x") {}.frame(width: 200, height: 100))
        panel.orderFrontRegardless()
        spin(0.2)
        #expect(!panel.isKeyWindow)
        let point = CGPoint(x: 100, y: 50)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            panel.sendEvent(event)
        }
        spin(0.2)
        let becameKey = panel.isKeyWindow
        panel.orderOut(nil)
        #expect(!becameKey, "notch panel took key focus on click")
    }
}
