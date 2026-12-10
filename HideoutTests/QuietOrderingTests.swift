import Foundation
import Testing

@testable import Hideout

/// A runner whose shortcut runs stay "in flight" until the test releases them, like a real
/// `shortcuts run` that takes 0.2 s. Do Not Disturb follows the last shortcut that finished.
final class GatedRunner: ShortcutRunning, @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [(name: String, continuation: CheckedContinuation<Bool, Never>)] = []
    private var _calls: [String] = []
    private var _focusOn = false

    var calls: [String] { lock.withLock { _calls } }
    var pendingNames: [String] { lock.withLock { pending.map(\.name) } }
    var focusOn: Bool { lock.withLock { _focusOn } }

    func run(_ name: String) async -> Bool {
        await withCheckedContinuation { continuation in
            lock.withLock {
                _calls.append(name)
                pending.append((name, continuation))
            }
        }
    }

    func runAndWait(_ name: String) -> Bool {
        lock.withLock {
            _calls.append(name)
            _focusOn = name == FocusShortcuts.onName
        }
        return true
    }

    /// Finishes the oldest in-flight run of `name`; its effect lands now.
    func finish(_ name: String) {
        let continuation: CheckedContinuation<Bool, Never>? = lock.withLock {
            guard let index = pending.firstIndex(where: { $0.name == name }) else { return nil }
            _focusOn = name == FocusShortcuts.onName
            return pending.remove(at: index).continuation
        }
        continuation?.resume(returning: true)
    }

    func waitFor(_ names: [String]) async {
        for _ in 0..<500 where pendingNames != names {
            try? await Task.sleep(for: .milliseconds(2))
        }
    }
}

@MainActor
private func tempBox() -> JournalBox {
    JournalBox(
        store: JournalStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-review-\(UUID().uuidString)/journal.json")))
}

/// Regression tests for the bugs the M2 review found. Each one failed before its fix.
@MainActor
struct QuietOrderingTests {
    private let on = FocusShortcuts.onName
    private let off = FocusShortcuts.offName

    private func monitor(_ runner: ShortcutRunning, _ box: JournalBox, settings: SharingMonitor.Settings = .init())
        -> SharingMonitor
    {
        SharingMonitor(
            matcher: SignatureMatcher(signatures: [], ownPID: 1),
            quiet: QuietController(runner: runner, journal: box)
        ) { settings }
    }

    /// Done Sharing, then Start Hideout again while "Off" still runs: the new share gets "On" after "Off".
    @Test func restartDuringOffTurnsFocusBackOn() async {
        let runner = GatedRunner()
        let monitor = monitor(runner, tempBox())

        let start = Task { await monitor.setManual(true) }
        await runner.waitFor([on])
        runner.finish(on)
        await start.value

        let end = Task { await monitor.endByUser() }
        await runner.waitFor([off])
        let again = Task { await monitor.setManual(true) }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(runner.pendingNames == [off])
        runner.finish(off)
        await runner.waitFor([on])
        runner.finish(on)
        await end.value
        await again.value

        #expect(monitor.isSharing)
        #expect(runner.calls == [on, off, on])
        #expect(runner.focusOn)
    }

    /// Start Hideout, then Done Sharing while "On" still runs: "Off" waits for "On", so Focus ends off.
    @Test func endDuringOnRunsOffAfterOn() async {
        let runner = GatedRunner()
        let box = tempBox()
        let monitor = monitor(runner, box)

        let start = Task { await monitor.setManual(true) }
        await runner.waitFor([on])
        let end = Task { await monitor.endByUser() }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(runner.pendingNames == [on])
        runner.finish(on)
        await runner.waitFor([off])
        runner.finish(off)
        await start.value
        await end.value

        #expect(!monitor.isSharing)
        #expect(!box.value.focusTurnedOn)
        #expect(!runner.focusOn)
    }

    /// Hideout's own "Off" leaves the `FocusModes` window up for a few seconds. A new share right
    /// then must not read it as "the user's Focus is on".
    @Test func lingeringIndicatorAfterOwnOffIsIgnored() async {
        let runner = FakeRunner()
        let quiet = QuietController(runner: runner, journal: tempBox())
        await quiet.sharingStarted(focusAlreadyOn: false)
        await quiet.sharingEnded()
        await quiet.sharingStarted(focusAlreadyOn: true)
        #expect(runner.calls == [on, off, on])
    }

    @Test func restoreNowKeepsJournalWhenOffFails() {
        let runner = FakeRunner()
        runner.succeed = false
        let box = tempBox()
        box.update { $0.focusTurnedOn = true }
        QuietController(runner: runner, journal: box).restoreNow()
        #expect(box.value.focusTurnedOn)
    }

    @Test func hotkeyDoesNothingWhileHideoutIsOff() async {
        let defaults = UserDefaults(suiteName: "ghost-review-\(UUID().uuidString)")!
        let runner = FakeRunner()
        let state = AppState(defaults: defaults, journal: tempBox(), signatures: [], runner: runner)
        state.isEnabled = false
        await state.toggleHideout()
        await state.monitor.tick()
        #expect(runner.calls.isEmpty)
        #expect(!state.monitor.isSharing)
    }

    @Test func crashRecoveryRunsWhileHideoutIsOff() async throws {
        let runner = FakeRunner()
        let box = tempBox()
        box.update { $0.focusTurnedOn = true }
        let monitor = monitor(runner, box, settings: .init(enabled: false))
        monitor.start(recover: true)
        monitor.stop()
        try await Task.sleep(for: .seconds(3.2))
        await monitor.tick()
        #expect(runner.calls == [off])
        #expect(!box.value.focusTurnedOn)
    }
}

struct SessionWithoutScreenRecordingTests {
    /// Without Screen Recording every title reads empty. A recording found by its process still
    /// starts a session, and that session has to end when the recording stops.
    @Test func recordingSessionEndsWithoutScreenRecording() throws {
        let m = SignatureMatcher(signatures: try SignatureFile.load().signatures, ownPID: 1)
        let otherWindow = WindowInfo(
            number: 10, ownerName: "Finder", ownerPID: 300, bundleID: nil, name: nil, layer: 0, alpha: 1,
            onScreen: true, sharingState: 0, x: 0, y: 0, width: 100, height: 100)
        let recording = RunningProcess(pid: 5, name: "screencapture", arguments: ["screencapture", "-pPviU"])
        let t0 = Date(timeIntervalSince1970: 1_000)
        func at(_ dt: Double, recording on: Bool) -> SystemSnapshot {
            SystemSnapshot(time: t0 + dt, windows: [otherWindow], processes: on ? [recording] : [])
        }

        var session = SharingSession()
        _ = session.update(m.observe(at(0, recording: true)), at: t0)
        #expect(session.update(m.observe(at(1, recording: true)), at: t0 + 1) == .started)
        for dt in stride(from: 2.0, through: 10, by: 1) {
            _ = session.update(m.observe(at(dt, recording: false)), at: t0 + dt)
        }
        #expect(!session.isSharing)
    }

    /// Titles readable, then lost mid-share (permission revoked): that still holds.
    @Test func losingTitlesMidShareStillHolds() {
        var s = SharingSession()
        let t0 = Date(timeIntervalSince1970: 1_000)
        _ = s.update(ShareObservation(sharing: ["zoom"]), at: t0)
        _ = s.update(ShareObservation(sharing: ["zoom"]), at: t0 + 1)
        _ = s.update(ShareObservation(titlesVisible: false), at: t0 + 60)
        #expect(s.isSharing && s.isHolding)
    }
}
