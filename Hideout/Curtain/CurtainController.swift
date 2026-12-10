import AppKit
import Observation
import os

/// Hides the user's private apps on request and puts them back when sharing ends.
/// Only touches what it changed itself, and never the app doing the sharing.
@Observable
@MainActor
final class CurtainController {
    /// True from the moment the user asks to hide until everything is restored.
    private(set) var isDrawn = false
    private(set) var settings: CurtainSettings

    @ObservationIgnored private let journal: JournalBox
    @ObservationIgnored private let store: CurtainStore
    @ObservationIgnored private let cover = DesktopCover()
    /// Windows minimized this session, with their elements. A crash loses these; the journal's
    /// frames are the fallback.
    @ObservationIgnored private var minimized: [(entry: RestoreJournal.MinimizedWindow, window: AXWindow)] = []
    /// Bumped by every restore. A draw that sees it change while it waits gives up.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Curtain")

    init(journal: JournalBox, store: CurtainStore = CurtainStore()) {
        self.journal = journal
        self.store = store
        settings = store.load()
        // After a crash mid-share the journal still lists what's hidden.
        isDrawn = !journal.value.hiddenApps.isEmpty || !journal.value.minimizedWindows.isEmpty
    }

    func updateSettings(_ change: (inout CurtainSettings) -> Void) {
        change(&settings)
        store.save(settings)
    }

    /// How many whole apps the button would hide right now. Windows aren't counted: finding
    /// them needs Accessibility calls, too slow for a menu, and most browsers have none to hide.
    func hideableAppCount(protecting protectedPIDs: Set<Int32>) -> Int {
        CurtainPlan.make(rules: settings.rules, running: runningApps(), protectedPIDs: protect(protectedPIDs))
            .appsToHide.count
    }

    /// Hides the apps and minimizes the windows the rules name. Returns how many things it hid.
    @discardableResult
    func draw(protecting protectedPIDs: Set<Int32>) async -> Int {
        guard !isDrawn else { return 0 }
        isDrawn = true
        let myGeneration = generation
        let plan = CurtainPlan.make(
            rules: settings.rules, running: runningApps(), protectedPIDs: protect(protectedPIDs))
        var count = 0

        for app in plan.appsToHide {
            guard let running = NSRunningApplication(processIdentifier: app.pid) else { continue }
            let entry = RestoreJournal.HiddenApp(bundleID: app.bundleID, pid: app.pid)
            journal.update { $0.hiddenApps.append(entry) }
            _ = running.hide()  // Returns false even when it works (M0).
            count += 1
        }

        if !plan.appsToSearch.isEmpty, AXIsProcessTrusted() {
            let windows = WindowList.snapshot()
            var claimed: Set<Int> = []
            for (app, rule) in plan.appsToSearch {
                for window in AXWindow.windows(of: app.pid) where !window.isMinimized && !window.isFullScreen {
                    guard rule.matchesTitle(window.title), let frame = window.frame,
                        let number = WindowIdentity.number(
                            forFrame: frame, pid: app.pid, in: windows, excluding: claimed)
                    else { continue }
                    claimed.insert(number)
                    let entry = RestoreJournal.MinimizedWindow(
                        pid: app.pid, windowNumber: number, bundleID: app.bundleID, x: frame.minX, y: frame.minY,
                        width: frame.width, height: frame.height)
                    journal.update { $0.minimizedWindows.append(entry) }
                    if window.setMinimized(true) {
                        minimized.append((entry, window))
                        count += 1
                    } else {
                        journal.update { $0.minimizedWindows.removeAll { $0 == entry } }
                    }
                }
            }
        }

        if settings.coverDesktop {
            await cover.show()
            if generation != myGeneration {
                // Restored while the wallpaper was being captured.
                cover.hide()
                return count
            }
        }
        logger.info("Hid \(count) apps and windows")
        return count
    }

    /// Watch's "hide it again": hides one app that came back to the front while sharing.
    /// Journaled like any other, so it comes back when sharing ends.
    func hideAgain(pid: Int32) {
        guard let app = NSRunningApplication(processIdentifier: pid), !app.isHidden,
            pid != ProcessInfo.processInfo.processIdentifier
        else { return }
        let entry = RestoreJournal.HiddenApp(bundleID: app.bundleIdentifier, pid: pid)
        if !journal.value.hiddenApps.contains(entry) {
            journal.update { $0.hiddenApps.append(entry) }
        }
        _ = app.hide()
    }

    /// Puts back everything in the journal: apps Hideout hid and windows it minimized.
    /// Also used on launch after a crash, when only the journal is left.
    func restore() {
        generation += 1
        cover.hide()
        let entries = journal.value
        var pending: [NSRunningApplication] = []
        for entry in entries.hiddenApps {
            guard let app = NSRunningApplication(processIdentifier: entry.pid), app.bundleIdentifier == entry.bundleID
            else { continue }
            if app.isHidden {
                _ = app.unhide()
            } else {
                pending.append(app)
            }
        }
        if !pending.isEmpty {
            // A hide asked for a moment ago may not have landed yet. Undo it once it does.
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                for app in pending where app.isHidden { _ = app.unhide() }
            }
        }

        var restoredInSession: Set<RestoreJournal.MinimizedWindow> = []
        for (entry, window) in minimized where window.isMinimized {
            window.setMinimized(false)
            restoredInSession.insert(entry)
        }
        for entry in entries.minimizedWindows where !restoredInSession.contains(entry) {
            restoreFromJournal(entry)
        }

        minimized.removeAll()
        journal.update {
            $0.hiddenApps.removeAll()
            $0.minimizedWindows.removeAll()
        }
        if isDrawn || !entries.hiddenApps.isEmpty || !entries.minimizedWindows.isEmpty {
            logger.info("Restored apps and windows")
        }
        isDrawn = false
    }

    /// After a crash: un-minimize the one minimized window of that app with the recorded frame.
    private func restoreFromJournal(_ entry: RestoreJournal.MinimizedWindow) {
        guard minimized.allSatisfy({ $0.entry != entry }) else { return }
        guard let app = NSRunningApplication(processIdentifier: entry.pid),
            entry.bundleID == nil || app.bundleIdentifier == entry.bundleID
        else { return }
        let candidates = AXWindow.windows(of: entry.pid).filter(\.isMinimized)
        let frames = candidates.map { $0.frame ?? .null }
        guard let index = WindowIdentity.uniqueMatch(for: entry.frame, among: frames) else {
            logger.error("Couldn't tell which minimized window to restore, leaving them")
            return
        }
        candidates[index].setMinimized(false)
    }

    private func protect(_ pids: Set<Int32>) -> Set<Int32> {
        pids.union([ProcessInfo.processInfo.processIdentifier])
    }

    private func runningApps() -> [CurtainApp] {
        NSWorkspace.shared.runningApplications.compactMap { app in
            guard let bundleID = app.bundleIdentifier, !app.isTerminated else { return nil }
            return CurtainApp(bundleID: bundleID, pid: app.processIdentifier, isHidden: app.isHidden)
        }
    }
}
