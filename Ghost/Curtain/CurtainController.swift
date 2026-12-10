import AppKit
import Observation
import os

/// Hides the user's private apps on request and puts them back when sharing ends.
/// Only touches what it changed itself, and never the app doing the sharing.
@Observable
@MainActor
final class CurtainController {
    private(set) var isDrawn = false
    private(set) var settings: CurtainSettings

    @ObservationIgnored private let journal: JournalBox
    @ObservationIgnored private let store: CurtainStore
    @ObservationIgnored private let cover = DesktopCover()
    /// Elements of the windows minimized this session. A crash loses them; the journal's
    /// window numbers are the fallback.
    @ObservationIgnored private var minimized: [RestoreJournal.MinimizedWindow: AXWindow] = [:]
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

    /// How many apps the button would hide right now (windows aren't counted: finding them
    /// needs Accessibility calls, which are too slow for a menu).
    func hideableAppCount(protecting protectedPIDs: Set<Int32>) -> Int {
        let plan = CurtainPlan.make(
            rules: settings.rules, running: runningApps(), protectedPIDs: protect(protectedPIDs))
        return plan.appsToHide.count + Set(plan.appsToSearch.map(\.app.pid)).count
    }

    /// Hides the apps and minimizes the windows the rules name. Returns how many things it hid.
    @discardableResult
    func draw(protecting protectedPIDs: Set<Int32>) async -> Int {
        let plan = CurtainPlan.make(
            rules: settings.rules, running: runningApps(), protectedPIDs: protect(protectedPIDs))
        var count = 0

        for app in plan.appsToHide {
            guard let running = NSRunningApplication(processIdentifier: app.pid) else { continue }
            let entry = RestoreJournal.HiddenApp(bundleID: app.bundleID, pid: app.pid)
            journal.update { $0.hiddenApps.append(entry) }
            _ = running.hide()  // Returns false even when it works (M0); isHidden is checked below.
            count += 1
        }

        if !plan.appsToSearch.isEmpty, AXIsProcessTrusted() {
            let windows = WindowList.snapshot()
            for (app, rule) in plan.appsToSearch {
                for window in AXWindow.windows(of: app.pid) where !window.isMinimized && !window.isFullScreen {
                    guard rule.matchesTitle(window.title), let frame = window.frame,
                        let number = WindowIdentity.number(forFrame: frame, pid: app.pid, in: windows)
                    else { continue }
                    let entry = RestoreJournal.MinimizedWindow(pid: app.pid, windowNumber: number)
                    journal.update { $0.minimizedWindows.append(entry) }
                    if window.setMinimized(true) {
                        minimized[entry] = window
                        count += 1
                    } else {
                        journal.update { $0.minimizedWindows.removeAll { $0 == entry } }
                    }
                }
            }
        }

        if settings.coverDesktop {
            await cover.show()
        }
        isDrawn = true
        logger.info("Hid \(count) apps and windows")

        // hide() works a moment later. Drop journal entries for apps that didn't hide,
        // so a later restore can't unhide something the user hid themselves.
        try? await Task.sleep(for: .milliseconds(800))
        let stillVisible = journal.value.hiddenApps.filter { entry in
            NSRunningApplication(processIdentifier: entry.pid).map { !$0.isHidden } ?? true
        }
        if !stillVisible.isEmpty {
            logger.error("\(stillVisible.count) apps didn't hide")
            journal.update { $0.hiddenApps.removeAll { stillVisible.contains($0) } }
        }
        return count
    }

    /// Puts back everything in the journal: apps Ghost hid and windows it minimized.
    /// Also used on launch after a crash, when only the journal is left.
    func restore() {
        let entries = journal.value
        for entry in entries.hiddenApps {
            guard let app = NSRunningApplication(processIdentifier: entry.pid), app.bundleIdentifier == entry.bundleID,
                app.isHidden
            else { continue }
            _ = app.unhide()
        }
        if !entries.minimizedWindows.isEmpty {
            let windows = WindowList.snapshot()
            for entry in entries.minimizedWindows {
                if let element = minimized[entry] {
                    element.setMinimized(false)
                    continue
                }
                for window in AXWindow.windows(of: entry.pid) where window.isMinimized {
                    guard let frame = window.frame,
                        WindowIdentity.number(forFrame: frame, pid: entry.pid, in: windows) == entry.windowNumber
                    else { continue }
                    window.setMinimized(false)
                }
            }
        }
        minimized.removeAll()
        cover.hide()
        journal.update {
            $0.hiddenApps.removeAll()
            $0.minimizedWindows.removeAll()
        }
        if isDrawn || !entries.hiddenApps.isEmpty || !entries.minimizedWindows.isEmpty {
            logger.info("Restored apps and windows")
        }
        isDrawn = false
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
