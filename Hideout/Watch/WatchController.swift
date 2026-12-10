import AppKit
import Observation
import os

/// While sharing, watches the app and window in front and warns when something private
/// comes up: a sound and a red mark on the menu bar icon. Titles stay in memory only.
@Observable
@MainActor
final class WatchController {
    private(set) var isAlerting = false
    private(set) var settings: WatchSettings

    @ObservationIgnored private var tracker = WatchTracker()
    @ObservationIgnored private let store: WatchStore
    @ObservationIgnored private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Watch")
    @ObservationIgnored var playSound: @MainActor () -> Void = {
        (NSSound(named: "Funk") ?? NSSound(named: "Basso"))?.play()
    }

    init(store: WatchStore = WatchStore()) {
        self.store = store
        settings = store.load()
    }

    func updateSettings(_ change: (inout WatchSettings) -> Void) {
        change(&settings)
        store.save(settings)
    }

    /// One look at the front window while sharing. Returns the PID to hide again, if any.
    @discardableResult
    /// - Parameter allowHideAgain: false in manual mode (Hideout can't tell which app shares) and
    ///   while the private apps aren't hidden ("again" means after Hide Private Apps).
    func check(
        front: FrontWindow?, privateBundleIDs: Set<String>, protectedPIDs: Set<Int32>, allowHideAgain: Bool = true
    ) -> Int32? {
        guard settings.isEnabled else {
            tracker.reset()
            isAlerting = false
            return nil
        }
        // The sharing app is never "private", but a sensitive title in it still counts.
        let reason = front.flatMap { front in
            WatchMatcher.reason(
                for: front, privateBundleIDs: protectedPIDs.contains(front.pid) ? [] : privateBundleIDs,
                patterns: settings.titlePatterns)
        }
        let matched = front.map { WatchMatcher.matchedPatterns(in: $0.title, patterns: settings.titlePatterns) } ?? []
        let action = tracker.update(
            front: front, reason: reason, hideAgain: settings.hideAgain && allowHideAgain, matched: matched)
        isAlerting = tracker.isAlerting
        switch action {
        case .none:
            return nil
        case .warn(let reason):
            warn(reason)
            return nil
        case .warnAndHide(let pid):
            warn(.privateApp)
            return pid
        }
    }

    func reset() {
        tracker.reset()
        isAlerting = false
    }

    private func warn(_ reason: WatchReason) {
        logger.info("Warning: \(reason == .privateApp ? "private app" : "sensitive title", privacy: .public) in front")
        if settings.playSound { playSound() }
    }
}

/// Reads and writes `~/Library/Application Support/Hideout/watch.json`.
struct WatchStore: Sendable {
    let url: URL

    init(url: URL = JournalStore.defaultURL.deletingLastPathComponent().appendingPathComponent("watch.json")) {
        self.url = url
    }

    func load() -> WatchSettings {
        guard let data = try? Data(contentsOf: url),
            let settings = try? JSONDecoder().decode(WatchSettings.self, from: data)
        else { return .defaults }
        return settings
    }

    func save(_ settings: WatchSettings) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? encoder.encode(settings).write(to: url, options: .atomic)
    }
}

enum FrontWindowReader {
    @MainActor
    static func frontApp() -> (pid: Int32, bundleID: String?)? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        return (app.processIdentifier, app.bundleIdentifier)
    }

    /// The focused window's title over Accessibility. Off the main thread is fine.
    static func read(pid: Int32, bundleID: String?) -> FrontWindow {
        let app = AXUIElementCreateApplication(pid)
        var window: CFTypeRef?
        var title = ""
        if AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success,
            let window, CFGetTypeID(window) == AXUIElementGetTypeID()
        {
            var value: CFTypeRef?
            // swift-format-ignore: NeverForceUnwrap
            if AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &value) == .success
            {
                title = value as? String ?? ""
            }
        }
        return FrontWindow(bundleID: bundleID, pid: pid, title: title)
    }
}
