import AppKit
import Observation
import SwiftUI

/// Ghost's notch surface: a small shape around the notch with a status dot, which opens into
/// a panel with the same controls as the menu bar on hover or click. On screens without a
/// notch it's a small glass pill at the top center.
@Observable
@MainActor
final class NotchController {
    private(set) var isExpanded = false
    @ObservationIgnored private var panel: NotchPanel?
    @ObservationIgnored private var collapseTask: Task<Void, Never>?
    @ObservationIgnored private var screenObserver: NSObjectProtocol?
    @ObservationIgnored private weak var state: AppState?
    private(set) var geometry: NotchGeometry?
    /// Height the expanded content asks for; the panel follows it.
    @ObservationIgnored private var expandedHeight: CGFloat = NotchGeometry.expandedSize.height

    func attach(_ state: AppState) {
        self.state = state
    }

    var isShown: Bool { panel != nil }

    func show() {
        guard panel == nil, let state, let screen = Self.targetScreen() else { return }
        let geometry = NotchGeometry.make(for: screen)
        self.geometry = geometry
        let panel = NotchPanel(contentRect: geometry.collapsedFrame)
        let root = NotchView(controller: self)
            .environment(state)
            .environment(\.controlActiveState, .key)
        panel.contentView = NSHostingView(rootView: root)
        panel.sharingType = CapturePolicy.sharingType
        panel.orderFrontRegardless()
        self.panel = panel
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.relayout() }
        }
    }

    func hide() {
        collapseTask?.cancel()
        panel?.orderOut(nil)
        panel = nil
        isExpanded = false
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
    }

    /// Hover in opens at once; hover out waits a moment so crossing the edge doesn't flicker.
    func hover(_ inside: Bool) {
        collapseTask?.cancel()
        if inside {
            setExpanded(true)
        } else {
            collapseTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                self?.setExpanded(false)
            }
        }
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != isExpanded, let panel, let geometry else { return }
        isExpanded = expanded
        let frame = expanded ? geometry.expandedFrame(height: expandedHeight) : geometry.collapsedFrame
        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.setFrame(frame, display: true, animate: animate)
    }

    func contentHeightChanged(_ height: CGFloat) {
        guard abs(height - expandedHeight) > 0.5 else { return }
        expandedHeight = height
        guard isExpanded, let panel, let geometry else { return }
        panel.setFrame(geometry.expandedFrame(height: height), display: true)
    }

    private func relayout() {
        guard panel != nil else { return }
        hide()
        show()
    }

    /// The built-in screen (the one with the notch), else the main screen.
    private static func targetScreen() -> NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main
    }
}

/// A borderless, non-activating panel above the menu bar that never takes focus from the
/// app being shared.
final class NotchPanel: NSPanel {
    init(contentRect: CGRect) {
        super.init(
            contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        // isFloatingPanel resets the level to .floating, so it goes first. Below the status bar
        // level macOS pushes the window out from under the menu bar.
        isFloatingPanel = true
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        title = "Ghost"
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
