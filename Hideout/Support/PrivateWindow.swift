import AppKit
import SwiftUI

/// Keeps Hideout's own windows out of screen captures (`NSWindow.sharingType = .none`).
/// On macOS 26.6.2 that hid them from ScreenCaptureKit, `screencapture`, Chrome and Zoom (M0).
enum CapturePolicy {
    /// Debug builds launched with `-HideoutAllowCapture YES` stay capturable, for screenshots.
    static var allowsCapture: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "HideoutAllowCapture")
        #else
            false
        #endif
    }

    static var sharingType: NSWindow.SharingType { allowsCapture ? .readOnly : .none }
}

extension View {
    func privateWindow() -> some View {
        background(WindowHook { $0.sharingType = CapturePolicy.sharingType })
    }
}

private struct WindowHook: NSViewRepresentable {
    let configure: @MainActor (NSWindow) -> Void

    func makeNSView(context: Context) -> HookView {
        HookView(configure: configure)
    }

    func updateNSView(_ view: HookView, context: Context) {
        if let window = view.window { configure(window) }
    }

    final class HookView: NSView {
        let configure: @MainActor (NSWindow) -> Void

        init(configure: @escaping @MainActor (NSWindow) -> Void) {
            self.configure = configure
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { configure(window) }
        }
    }
}
