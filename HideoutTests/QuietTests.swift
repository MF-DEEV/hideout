import Foundation
import Testing

@testable import Hideout

final class FakeRunner: ShortcutRunning, @unchecked Sendable {
    private let lock = NSLock()
    private var _calls: [String] = []
    var succeed = true

    var calls: [String] { lock.withLock { _calls } }

    func run(_ name: String) async -> Bool { runAndWait(name) }

    func runAndWait(_ name: String) -> Bool {
        lock.withLock { _calls.append(name) }
        return succeed
    }
}

@MainActor
struct QuietTests {
    private func journal(_ url: URL? = nil) -> (JournalBox, JournalStore) {
        let store = JournalStore(
            url: url
                ?? FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json"))
        return (JournalBox(store: store), store)
    }

    @Test func turnsFocusOnAndOff() async {
        let runner = FakeRunner()
        let (box, store) = journal()
        let quiet = QuietController(runner: runner, journal: box)
        await quiet.sharingStarted(focusAlreadyOn: false)
        #expect(runner.calls == ["Hideout Focus On"])
        #expect(store.load().focusTurnedOn)
        await quiet.sharingEnded()
        #expect(runner.calls == ["Hideout Focus On", "Hideout Focus Off"])
        #expect(!store.load().focusTurnedOn)
        #expect(!FileManager.default.fileExists(atPath: store.url.path))
    }

    @Test func leavesAnExistingFocusAlone() async {
        let runner = FakeRunner()
        let quiet = QuietController(runner: runner, journal: journal().0)
        await quiet.sharingStarted(focusAlreadyOn: true)
        await quiet.sharingEnded()
        #expect(runner.calls.isEmpty)
    }

    @Test func failedOffKeepsTheJournalForNextLaunch() async {
        let runner = FakeRunner()
        let (box, _) = journal()
        let quiet = QuietController(runner: runner, journal: box)
        await quiet.sharingStarted(focusAlreadyOn: false)
        runner.succeed = false
        await quiet.sharingEnded()
        #expect(box.value.focusTurnedOn)
    }

    @Test func failedShortcutLeavesNothingToUndo() async {
        let runner = FakeRunner()
        runner.succeed = false
        let (box, _) = journal()
        let quiet = QuietController(runner: runner, journal: box)
        await quiet.sharingStarted(focusAlreadyOn: false)
        #expect(!box.value.focusTurnedOn)
    }

    @Test func journalSurvivesARelaunch() async {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json")
        let first = QuietController(runner: FakeRunner(), journal: JournalBox(store: JournalStore(url: url)))
        await first.sharingStarted(focusAlreadyOn: false)
        // Crash here. The next launch reads the journal and undoes it.
        let runner = FakeRunner()
        let box = JournalBox(store: JournalStore(url: url))
        #expect(box.value.focusTurnedOn)
        await QuietController(runner: runner, journal: box).sharingEnded()
        #expect(runner.calls == ["Hideout Focus Off"])
        #expect(JournalStore(url: url).load() == RestoreJournal())
    }

    @Test func restoreNowBlocksAndClears() {
        let runner = FakeRunner()
        let (box, _) = journal()
        box.update { $0.focusTurnedOn = true }
        QuietController(runner: runner, journal: box).restoreNow()
        #expect(runner.calls == ["Hideout Focus Off"])
        #expect(!box.value.focusTurnedOn)
    }

    @Test func corruptJournalReadsAsEmpty() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ghost-tests-\(UUID().uuidString).json")
        try Data("{not json".utf8).write(to: url)
        #expect(JournalStore(url: url).load() == RestoreJournal())
    }
}

@MainActor
struct MonitorTests {
    @Test func quickManualOnOffStillTurnsFocusOff() async {
        let runner = FakeRunner()
        let box = JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory
                    .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json")))
        let monitor = SharingMonitor(
            matcher: SignatureMatcher(signatures: [], ownPID: 1),
            quiet: QuietController(runner: runner, journal: box)
        ) { SharingMonitor.Settings() }
        await monitor.setManual(true)
        #expect(monitor.isSharing)
        #expect(runner.calls == ["Hideout Focus On"])
        await monitor.setManual(false)
        #expect(!monitor.isSharing)
        #expect(runner.calls == ["Hideout Focus On", "Hideout Focus Off"])
    }

    @Test func quietOffDoesNothing() async {
        let runner = FakeRunner()
        let box = JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory
                    .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json")))
        let monitor = SharingMonitor(
            matcher: SignatureMatcher(signatures: [], ownPID: 1),
            quiet: QuietController(runner: runner, journal: box)
        ) { SharingMonitor.Settings(quiet: false) }
        await monitor.setManual(true)
        await monitor.setManual(false)
        #expect(runner.calls.isEmpty)
    }
}
