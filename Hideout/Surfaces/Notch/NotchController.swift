import AppKit
import Observation
import SwiftUI

/// Hideout's notch surface: a small shape around the notch with a status dot, which opens into
/// a panel with the same controls as the menu bar on hover or click. On screens without a
/// notch it's a small glass pill at the top center.
@Observable
@MainActor
final class NotchController {
    private(set) var isExpanded = false
    @ObservationIgnored private var panel: NotchPanel?
    @ObservationIgnored private var collapseTask: Task<Void, Never>?
    /// While expanded, checks where the mouse is. SwiftUI's hover can miss the exit when the
    /// pointer jumps away, which left the panel open in a test.
    @ObservationIgnored private var mouseWatch: Timer?
    @ObservationIgnored private var screenObserver: NSObjectProtocol?
    @ObservationIgnored private weak var state: AppState?
    private(set) var geometry: NotchGeometry?
    /// Height the expanded content asks for; the panel follows it.
    @ObservationIgnored private var expandedHeight: CGFloat = NotchGeometry.expandedSize.height

    /// Whether the settings want the notch shown. A screen change rebuilds it while this is on.
    @ObservationIgnored private var wanted = false

    func attach(_ state: AppState) {
        self.state = state
        guard screenObserver == nil else { return }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.relayout() }
        }
    }

    var isShown: Bool { panel != nil }

    func show() {
        wanted = true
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
        if Self.pinnedOpen { setExpanded(true) }
    }

    /// Debug builds launched with `-HideoutNotchOpen YES` keep the notch open, so screenshots
    /// of it don't need the mouse.
    private static var pinnedOpen: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "HideoutNotchOpen")
        #else
            false
        #endif
    }

    func hide() {
        wanted = false
        removePanel()
    }

    private func removePanel() {
        mouseWatch?.invalidate()
        mouseWatch = nil
        collapseTask?.cancel()
        panel?.orderOut(nil)
        panel = nil
        isExpanded = false
    }

    /// Hover in opens at once; hover out waits a moment so crossing the edge doesn't flicker.
    func hover(_ inside: Bool) {
        guard !Self.pinnedOpen else { return }
        collapseTask?.cancel()
        collapseTask = nil
        if inside {
            setExpanded(true)
        } else {
            collapseTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                self?.collapseTask = nil
                self?.setExpanded(false)
            }
        }
    }

    func setExpanded(_ expanded: Bool) {
        guard expanded != isExpanded, let panel, let geometry else { return }
        isExpanded = expanded
        mouseWatch?.invalidate()
        mouseWatch = nil
        if expanded {
            mouseWatch = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.checkMouse() }
            }
        }
        let frame = expanded ? geometry.expandedFrame(height: expandedHeight) : geometry.collapsedFrame
        move(panel, to: frame)
    }

    /// Animates through the animator, so a later frame replaces one still on its way. The
    /// content's height arrives while the panel is opening; `setFrame(_:display:animate:)` let
    /// that animation finish on the old height and cut off the bottom of the panel.
    private func move(_ panel: NSPanel, to frame: CGRect) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            panel.setFrame(frame, display: true)
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame, display: true)
        }
    }

    private func checkMouse() {
        guard isExpanded, !Self.pinnedOpen, let panel else { return }
        if !panel.frame.insetBy(dx: -4, dy: -4).contains(NSEvent.mouseLocation), collapseTask == nil {
            hover(false)
        }
    }

    func contentHeightChanged(_ height: CGFloat) {
        guard abs(height - expandedHeight) > 0.5 else { return }
        expandedHeight = height
        guard isExpanded, let panel, let geometry else { return }
        move(panel, to: geometry.expandedFrame(height: height))
    }

    /// Screens changed: rebuild on the right screen. If no screen is there for a moment, the
    /// next change brings the notch back because `wanted` stays on.
    private func relayout() {
        guard wanted else { return }
        removePanel()
        show()
    }

    /// The built-in screen (the one with the notch), else the menu bar screen.
    private static func targetScreen() -> NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.screens.first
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
        // Clicks work without making the panel key, so keystrokes (and ⌘Q) keep going to the
        // app being shared.
        becomesKeyOnlyIfNeeded = true
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        title = "Hideout"
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
