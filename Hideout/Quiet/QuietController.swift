import Foundation
import Observation
import os

/// Runs a shortcut by name. A protocol so tests can count calls instead of changing Focus.
protocol ShortcutRunning: Sendable {
    func run(_ name: String) async -> Bool
    func runAndWait(_ name: String) -> Bool
}

struct ShortcutsCLI: ShortcutRunning {
    /// A shortcut that shows a prompt or hangs must not stall detection.
    var timeout: TimeInterval = 10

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
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning, Date() < deadline {
            Thread.sleep(forTimeInterval: 0.02)
        }
        if process.isRunning {
            process.terminate()
            return false
        }
        return process.terminationStatus == 0
    }
}

/// Turns Do Not Disturb on when sharing starts and off when it ends, but only if Hideout was
/// the one that turned it on. A Focus that was already on is left alone.
///
/// Every change runs in order through one queue: a `shortcuts run` takes about 0.2 s, and a
/// quick Start Hideout, Done Sharing, Start Hideout must not let two shortcuts race.
@MainActor
final class QuietController {
    private let runner: ShortcutRunning
    private let journal: JournalBox
    private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Quiet")
    private var queue: Task<Void, Never>?
    private var onInFlight = false
    /// When Hideout last turned Focus off. Control Centre's `FocusModes` window lingers a few
    /// seconds after that, so a reading of "a Focus is on" right then is Hideout's own leftover.
    private var lastOff: Date?
    private let lingerTime: TimeInterval = 8

    init(runner: ShortcutRunning = ShortcutsCLI(), journal: JournalBox) {
        self.runner = runner
        self.journal = journal
    }

    /// `focusAlreadyOn` comes from the `FocusModes` window in the latest snapshot.
    func sharingStarted(focusAlreadyOn: Bool) async {
        let seenAt = Date()
        await enqueue { await self.turnOn(focusAlreadyOn: focusAlreadyOn, seenAt: seenAt) }
    }

    /// Runs "Hideout Focus Off" whenever Hideout turned Focus on. The `FocusModes` reading can be a
    /// second old, and turning Do Not Disturb off when it's already off changes nothing.
    func sharingEnded() async {
        await enqueue { await self.turnOff() }
    }

    /// For quitting: blocks until the shortcut finishes (about 0.2 s). Keeps the journal if it
    /// fails, so the next launch tries again.
    func restoreNow() {
        if onInFlight {
            // An "On" is still running; let it land first so "Off" wins.
            Thread.sleep(forTimeInterval: 0.5)
        }
        guard journal.value.focusTurnedOn || onInFlight else { return }
        if runner.runAndWait(FocusShortcuts.offName) {
            journal.update { $0.focusTurnedOn = false }
        }
    }

    private func enqueue(_ operation: @escaping @MainActor () async -> Void) async {
        let previous = queue
        let task = Task { @MainActor in
            await previous?.value
            await operation()
        }
        queue = task
        await task.value
    }

    private func turnOn(focusAlreadyOn: Bool, seenAt: Date) async {
        guard !journal.value.focusTurnedOn else { return }
        let leftover = lastOff.map { seenAt.timeIntervalSince($0) < lingerTime } ?? false
        if focusAlreadyOn, !leftover {
            logger.info("A Focus is already on, leaving it")
            return
        }
        // Write first: if Hideout dies right after the shortcut, the next launch still turns it off.
        journal.update { $0.focusTurnedOn = true }
        onInFlight = true
        let ok = await runner.run(FocusShortcuts.onName)
        onInFlight = false
        if ok {
            logger.info("Do Not Disturb on")
        } else {
            logger.error("Couldn't run \(FocusShortcuts.onName, privacy: .public)")
            journal.update { $0.focusTurnedOn = false }
        }
    }

    private func turnOff() async {
        guard journal.value.focusTurnedOn else { return }
        guard await runner.run(FocusShortcuts.offName) else {
            logger.error("Couldn't run \(FocusShortcuts.offName, privacy: .public)")
            return
        }
        lastOff = Date()
        journal.update { $0.focusTurnedOn = false }
        logger.info("Do Not Disturb restored")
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
