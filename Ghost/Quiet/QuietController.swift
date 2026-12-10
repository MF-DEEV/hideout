import Foundation
import Observation
import os

/// Runs a shortcut by name. A protocol so tests can count calls instead of changing Focus.
protocol ShortcutRunning: Sendable {
    func run(_ name: String) async -> Bool
    func runAndWait(_ name: String) -> Bool
}

struct ShortcutsCLI: ShortcutRunning {
    func run(_ name: String) async -> Bool {
        await Task.detached(priority: .userInitiated) { runAndWait(name) }.value
    }

    func runAndWait(_ name: String) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
        process.arguments = ["run", name]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return false
        }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}

/// Turns Do Not Disturb on when sharing starts and off when it ends, but only if Ghost was
/// the one that turned it on. A Focus that was already on is left alone.
@MainActor
final class QuietController {
    private let runner: ShortcutRunning
    private let journal: JournalBox
    private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Quiet")

    init(runner: ShortcutRunning = ShortcutsCLI(), journal: JournalBox) {
        self.runner = runner
        self.journal = journal
    }

    /// `focusAlreadyOn` comes from the `FocusModes` window in the snapshot taken before.
    func sharingStarted(focusAlreadyOn: Bool) async {
        guard !journal.value.focusTurnedOn else { return }
        guard !focusAlreadyOn else {
            logger.info("A Focus is already on, leaving it")
            return
        }
        // Write first: if Ghost dies right after the shortcut, the next launch still turns it off.
        journal.update { $0.focusTurnedOn = true }
        if await runner.run(FocusShortcuts.onName) {
            logger.info("Do Not Disturb on")
        } else {
            logger.error("Couldn't run \(FocusShortcuts.onName, privacy: .public)")
            journal.update { $0.focusTurnedOn = false }
        }
    }

    /// Runs "Ghost Focus Off" whenever Ghost turned Focus on. The `FocusModes` reading can be a
    /// second old, and turning Do Not Disturb off when it's already off changes nothing.
    func sharingEnded() async {
        guard journal.value.focusTurnedOn else { return }
        if !(await runner.run(FocusShortcuts.offName)) {
            logger.error("Couldn't run \(FocusShortcuts.offName, privacy: .public)")
            return
        }
        journal.update { $0.focusTurnedOn = false }
        logger.info("Do Not Disturb restored")
    }

    /// For quitting: blocks until the shortcut finishes (about 0.2 s).
    func restoreNow() {
        guard journal.value.focusTurnedOn else { return }
        _ = runner.runAndWait(FocusShortcuts.offName)
        journal.update { $0.focusTurnedOn = false }
    }
}

/// The journal in memory, saved on every change.
@Observable
@MainActor
final class JournalBox {
    private(set) var value: RestoreJournal
    @ObservationIgnored private let store: JournalStore

    init(store: JournalStore = JournalStore()) {
        self.store = store
        value = store.load()
    }

    func update(_ change: (inout RestoreJournal) -> Void) {
        change(&value)
        store.save(value)
    }
}
