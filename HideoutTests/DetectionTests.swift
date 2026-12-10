import Foundation
import Testing

@testable import Hideout

/// The tests run inside Hideout.app, so the main bundle holds the shipped `signatures.json`.
private func loadSignatures() throws -> SignatureFile {
    try SignatureFile.load()
}

private final class BundleToken {}

private func matcher() throws -> SignatureMatcher {
    SignatureMatcher(signatures: try loadSignatures().signatures, ownPID: 1)
}

private func snapshot(_ frame: FixtureFrame) -> SystemSnapshot {
    SystemSnapshot(time: Date(timeIntervalSince1970: frame.t), windows: frame.windows, processes: frame.processes)
}

/// Replays a fixture through the matcher and the session, returning (time, isSharing) per frame.
private func replay(_ name: String, session: SharingSession = SharingSession()) throws -> [(t: Double, sharing: Bool)] {
    let m = try matcher()
    var session = session
    return try Fixtures.frames(name).map { frame in
        _ = session.update(m.observe(snapshot(frame)), at: Date(timeIntervalSince1970: frame.t))
        return (frame.t, session.isSharing)
    }
}

struct SignatureFileTests {
    @Test func bundledFileDecodesAndExpandsBrowsers() throws {
        let file = try loadSignatures()
        let bar = try #require(file.signatures.first { $0.id == "chromium-bar" })
        #expect(bar.window?.owners.contains("Google Chrome") == true)
        #expect(bar.window?.owners.contains("$browsers") == false)
        #expect(Set(file.signatures.map(\.id)).count == file.signatures.count)
    }

    @Test(arguments: [
        (["screencapture", "-v"], true),
        (["screencapture", "-pPviU"], true),
        (["screencapture", "-i", "-c"], false),
        (["screencapture", "--verbose"], false),
        (["screencapture"], false),
    ])
    func recordingFlag(arguments: [String], expected: Bool) throws {
        let rule = try #require(try loadSignatures().signatures.first { $0.id == "screen-recording" }?.process)
        #expect(rule.matches(RunningProcess(pid: 9, name: "screencapture", arguments: arguments)) == expected)
    }

    @Test func procArgsParsing() {
        var buffer: [UInt8] = []
        withUnsafeBytes(of: Int32(2)) { buffer.append(contentsOf: $0) }
        buffer.append(contentsOf: Array("/usr/sbin/screencapture".utf8) + [0, 0, 0])
        buffer.append(contentsOf: Array("screencapture".utf8) + [0])
        buffer.append(contentsOf: Array("-pPviU".utf8) + [0])
        buffer.append(contentsOf: Array("PATH=/usr/bin".utf8) + [0])
        #expect(ProcessList.parseProcArgs(buffer) == ["screencapture", "-pPviU"])
    }
}

struct MatcherTests {
    @Test func chromeScreenShare() throws {
        let m = try matcher()
        let observations = try Fixtures.frames("chrome-test-screen").map { m.observe(snapshot($0)) }
        #expect(observations.contains { $0.sharing.contains("chromium-bar") })
    }

    @Test func chromeWindowShareAndSystemPicker() throws {
        let m = try matcher()
        let observations = try Fixtures.frames("chrome-test-window").map { m.observe(snapshot($0)) }
        #expect(observations.first?.pickers.contains("system-picker") == true)
        #expect(observations.contains { $0.sharing.contains("chromium-bar") })
        #expect(observations.last?.sharing.isEmpty == true)
    }

    @Test func pickerAloneIsNotSharing() throws {
        let m = try matcher()
        for frame in try Fixtures.frames("chrome-test-syspicker") {
            #expect(m.observe(snapshot(frame)).sharing.isEmpty)
        }
    }

    @Test func idleCaptureIndicatorIsNotSharing() throws {
        #expect(try replay("idle-av").allSatisfy { !$0.sharing })
    }

    @Test func hiddenChromeBarHoldsWhileIndicatorIsOn() throws {
        let m = try matcher()
        let observations = try Fixtures.frames("chrome-test-hide").map { m.observe(snapshot($0)) }
        // Frame 0: a bar left over from an earlier share, off screen, indicator off.
        #expect(observations[0].sharing.isEmpty && observations[0].holding.isEmpty)
        // Frames 4 to 7: the user pressed Hide; the bar is off screen, the indicator on.
        for observation in observations[4...7] {
            #expect(observation.holding == ["chromium-bar"])
        }
    }

    @Test func kindsFilter() throws {
        let m = try matcher()
        let frame = try #require(
            try Fixtures.frames("chrome-test-screen").last { m.observe(snapshot($0)).sharing.contains("chromium-bar") })
        #expect(m.observe(snapshot(frame), kinds: [.recording]).sharing.isEmpty)
    }

    @Test func screenRecordingProcess() {
        let m = SignatureMatcher(signatures: (try? loadSignatures().signatures) ?? [], ownPID: 1)
        let snapshot = SystemSnapshot(
            time: .now, windows: [],
            processes: [RunningProcess(pid: 5, name: "screencapture", arguments: ["screencapture", "-v", "out.mov"])])
        #expect(m.observe(snapshot).sharing == ["screen-recording"])
    }

    @Test func tabShareThroughAccessibility() throws {
        let m = try matcher()
        let snapshot = SystemSnapshot(
            time: .now, windows: [], processes: [],
            axTitles: [AXWindowTitle(ownerName: "Google Chrome", pid: 7, title: "Meet – Tab content shared")])
        #expect(m.observe(snapshot).sharing == ["chromium-tab"])
    }

    @Test func focusIndicator() {
        let m = SignatureMatcher(signatures: [], ownPID: 1)
        let focus = WindowInfo(
            number: 1, ownerName: "Control Centre", ownerPID: 2, bundleID: nil, name: "FocusModes", layer: 25,
            alpha: 1, onScreen: true, sharingState: 1, x: 0, y: 0, width: 38, height: 33)
        #expect(m.observe(SystemSnapshot(time: .now, windows: [focus], processes: [])).focusOn)
    }
}

struct SessionReplayTests {
    @Test func chromeHideKeepsSharingUntilIndicatorGoesOff() throws {
        let frames = try replay("chrome-test-hide")
        // Frames 4 to 7 have a hidden bar: still sharing.
        #expect(frames[4...7].allSatisfy { $0.sharing })
        // About 5 s after the bar and indicator are gone, the session ends.
        let stopped = frames[8].t
        #expect(frames.filter { $0.t >= stopped + 5 }.allSatisfy { !$0.sharing })
    }

    @Test func zoomSessionFollowsTheMarks() throws {
        let frames = try replay("zoom-session")
        let marks = try zoomMarks()
        func sharing(at mark: String, plus seconds: Double) -> Bool? {
            guard let t = marks[mark] else { return nil }
            return frames.last { $0.t <= t + seconds }?.sharing
        }
        #expect(sharing(at: "join (video off, muted)", plus: 3) == false)
        #expect(sharing(at: "share-picker-open", plus: 3) == false)
        #expect(sharing(at: "share-screen-start-2", plus: 6) == true)
        #expect(sharing(at: "hide-controls", plus: 3) == true)
        #expect(sharing(at: "share-window-start", plus: 6) == true)
        #expect(sharing(at: "meeting-ended", plus: 8) == false)
    }

    /// `zoom-session.marks.txt` holds local times (Europe/Warsaw) on the recording day.
    private func zoomMarks() throws -> [String: Double] {
        let url = try #require(
            Bundle(for: BundleToken.self).url(
                forResource: "zoom-session.marks", withExtension: "txt", subdirectory: "Fixtures/windowlists"))
        let first = try #require(try Fixtures.frames("zoom-session").first)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        let day = calendar.startOfDay(for: Date(timeIntervalSince1970: first.t))
        var marks: [String: Double] = [:]
        for line in try String(contentsOf: url, encoding: .utf8).split(separator: "\n") {
            let parts = line.split(separator: " ", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let hms = parts[0].split(separator: ":").compactMap { Double($0) }
            guard hms.count == 3 else { continue }
            let t = day.timeIntervalSince1970 + hms[0] * 3600 + hms[1] * 60 + hms[2]
            marks[String(parts[1]), default: t] = marks[String(parts[1])] ?? t
        }
        return marks
    }
}

struct SessionRuleTests {
    private func obs(_ sharing: Set<String> = [], holding: Set<String> = [], titles: Bool = true) -> ShareObservation {
        ShareObservation(sharing: sharing, holding: holding, titlesVisible: titles)
    }

    private let t0 = Date(timeIntervalSince1970: 1_000)

    @Test func startsAfterOneSecondNotBefore() {
        var s = SharingSession()
        #expect(s.update(obs(["zoom"]), at: t0) == nil)
        #expect(s.update(obs(["zoom"]), at: t0 + 0.5) == nil)
        #expect(s.update(obs(["zoom"]), at: t0 + 1) == .started)
        #expect(s.sources == ["zoom"])
    }

    @Test func blipDoesNotStart() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(), at: t0 + 0.9)
        #expect(s.update(obs(["zoom"]), at: t0 + 1.5) == nil)
        #expect(!s.isSharing)
    }

    @Test func endsFiveSecondsAfterLastSource() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(["zoom"]), at: t0 + 1)
        #expect(s.update(obs(), at: t0 + 3) == nil)
        #expect(s.update(obs(), at: t0 + 5.9) == nil)
        #expect(s.update(obs(), at: t0 + 6) == .ended)
    }

    @Test func gapShorterThanEndDelayKeepsSharing() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(["zoom"]), at: t0 + 1)
        _ = s.update(obs(), at: t0 + 4)
        #expect(s.update(obs(["zoom"]), at: t0 + 5) == nil)
        #expect(s.update(obs(), at: t0 + 9) == nil)
        #expect(s.isSharing)
    }

    @Test func overlappingSourcesKeepTheSession() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(["zoom", "screen-recording"]), at: t0 + 1)
        _ = s.update(obs(["screen-recording"]), at: t0 + 10)
        #expect(s.isSharing)
        #expect(s.sources == ["screen-recording"])
    }

    @Test func holdingCannotStartASession() {
        var s = SharingSession()
        _ = s.update(obs(holding: ["chromium-bar"]), at: t0)
        #expect(s.update(obs(holding: ["chromium-bar"]), at: t0 + 5) == nil)
        #expect(!s.isSharing)
    }

    @Test func holdingKeepsASessionAlive() {
        var s = SharingSession()
        _ = s.update(obs(["chromium-bar"]), at: t0)
        _ = s.update(obs(["chromium-bar"]), at: t0 + 1)
        _ = s.update(obs(holding: ["chromium-bar"]), at: t0 + 30)
        #expect(s.isSharing && s.isHolding)
    }

    @Test func unreadableTitlesHoldInsteadOfEnding() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(["zoom"]), at: t0 + 1)
        #expect(s.update(obs(titles: false), at: t0 + 60) == nil)
        #expect(s.isSharing && s.isHolding)
    }

    @Test func manualStartsAndStopsAtOnce() {
        var s = SharingSession()
        #expect(s.setManual(true, at: t0) == .started)
        #expect(s.update(obs(), at: t0 + 60) == nil)
        #expect(s.isSharing)
        #expect(s.setManual(false, at: t0 + 61) == .ended)
    }

    @Test func manualOffKeepsDetectedShare() {
        var s = SharingSession()
        _ = s.setManual(true, at: t0)
        _ = s.update(obs(["zoom"]), at: t0 + 1)
        #expect(s.setManual(false, at: t0 + 2) == nil)
        #expect(s.isSharing)
    }

    @Test func userEndIgnoresStuckSourceUntilItGoes() {
        var s = SharingSession()
        _ = s.update(obs(["zoom"]), at: t0)
        _ = s.update(obs(["zoom"]), at: t0 + 1)
        #expect(s.endByUser() == .ended)
        #expect(s.update(obs(["zoom"]), at: t0 + 2) == nil)
        #expect(s.update(obs(["zoom"]), at: t0 + 10) == nil)
        _ = s.update(obs(), at: t0 + 11)
        _ = s.update(obs(["zoom"]), at: t0 + 12)
        #expect(s.update(obs(["zoom"]), at: t0 + 13) == .started)
    }
}
