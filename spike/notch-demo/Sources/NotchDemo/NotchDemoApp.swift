// M0 spike, experiment 6: does DynamicNotchKit fit, and how do MenuBarExtra(.window) and a
// Liquid Glass panel look on macOS 26?
// Run: swift run --package-path spike/notch-demo
// It shows a MenuBarExtra in window style, a DynamicNotchKit panel (notch style, expanded),
// a DynamicNotchKit panel forced to the floating style, and a hand-made NSPanel with glassEffect.
// It prints the window numbers so screenshots can be taken with `screencapture -l <id>`.

import AppKit
import DynamicNotchKit
import SwiftUI

struct WarningContent: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
            VStack(alignment: .leading, spacing: 2) {
                Text("You're sharing your screen")
                    .font(.headline)
                Text("Focus is on. 4 private apps are open.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button("Hide them") {}
                .buttonStyle(.glassProminent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 400)
        // Panels of an accessory app are never key, so controls draw as inactive (dimmed)
        // unless this is forced.
        .environment(\.controlActiveState, .key)
    }
}

struct SettingsForm: View {
    @State private var focus = true
    @State private var calls = true
    @State private var recordings = false
    @State private var surface = 0
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "eye.slash")
                Text("Ghost").font(.headline)
                Spacer()
                Text("Not sharing").foregroundStyle(.secondary)
            }
            Divider()
            Toggle("Turn on Focus when sharing", isOn: $focus)
            Toggle("React to calls", isOn: $calls)
            Toggle("React to screen recordings", isOn: $recordings)
            Picker("Show Ghost in", selection: $surface) {
                Text("Menu bar").tag(0)
                Text("Notch").tag(1)
                Text("Nowhere").tag(2)
            }
            Divider()
            HStack {
                Button("Settings…") {}
                Spacer()
                Button("Go Ghost") {}.buttonStyle(.glassProminent)
            }
        }
        .toggleStyle(.switch)
        .padding(16)
        .frame(width: 300)
    }
}

@MainActor
final class Demo {
    static let shared = Demo()
    var notch: DynamicNotch<WarningContent, Image, EmptyView>?
    var floating: DynamicNotch<WarningContent, EmptyView, EmptyView>?
    var glassPanel: NSPanel?

    func start() {
        let mode = ProcessInfo.processInfo.environment["DEMO"] ?? "all"
        Task {
            if mode == "all" || mode == "notch" {
                let n = DynamicNotch(hoverBehavior: [.keepVisible], style: .notch) {
                    WarningContent()
                } compactLeading: {
                    Image(systemName: "eye.slash")
                }
                notch = n
                await n.expand()
            }
            if mode == "all" || mode == "floating" {
                let f = DynamicNotch(hoverBehavior: [.keepVisible], style: .floating) { WarningContent() }
                floating = f
                await f.expand()
            }
            if mode == "all" || mode == "glass" {
                showGlassPanel()
            }
            try? await Task.sleep(for: .seconds(1.5))
            printWindows()
        }
    }

    func showGlassPanel() {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 80),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.title = "Ghost glass panel"
        panel.contentView = NSHostingView(
            rootView: WarningContent()
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
                .padding(12))
        if let screen = NSScreen.main {
            let size = panel.contentView!.fittingSize
            panel.setFrame(
                NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.midY - size.height / 2,
                       width: size.width, height: size.height), display: true)
        }
        panel.orderFrontRegardless()
        glassPanel = panel
    }

    func printWindows() {
        let pid = ProcessInfo.processInfo.processIdentifier
        let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
        for w in list where (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid {
            let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
            print("window \(w[kCGWindowNumber as String] ?? "?") layer \(w[kCGWindowLayer as String] ?? "?") name \(w[kCGWindowName as String] ?? "") bounds \(b["X"] ?? 0),\(b["Y"] ?? 0) \(b["Width"] ?? 0)x\(b["Height"] ?? 0) onscreen \(w[kCGWindowIsOnscreen as String] ?? false)")
        }
        fflush(stdout)
    }
}

@main
struct NotchDemoApp: App {
    init() {
        NSApplication.shared.setActivationPolicy(.accessory)
        DispatchQueue.main.async { Demo.shared.start() }
    }
    var body: some Scene {
        MenuBarExtra("Ghost", systemImage: "eye.slash") {
            SettingsForm()
        }
        .menuBarExtraStyle(.window)
    }
}
