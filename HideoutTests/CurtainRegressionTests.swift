import Foundation
import Testing

@testable import Hideout

/// Regression tests for the bugs the M3 review found.
struct CurtainRegressionTests {
    private func window(_ number: Int, pid: Int32 = 7, onScreen: Bool = true) -> WindowInfo {
        WindowInfo(
            number: number, ownerName: "Chrome", ownerPID: pid, bundleID: nil, name: nil, layer: 0, alpha: 1,
            onScreen: onScreen, sharingState: 1, x: 0, y: 25, width: 1512, height: 920)
    }

    private let zoomed = CGRect(x: 0, y: 25, width: 1512, height: 920)

    /// Two zoomed browser windows share a frame; each gets its own number once claimed.
    @Test func twoWindowsWithTheSameFrameGetDistinctNumbers() {
        let windows = [window(101), window(102)]
        let first = WindowIdentity.number(forFrame: zoomed, pid: 7, in: windows)
        let second = WindowIdentity.number(forFrame: zoomed, pid: 7, in: windows, excluding: [first ?? -1])
        #expect(first == 101)
        #expect(second == 102)
    }

    /// After a crash, two minimized windows with the recorded frame: Hideout can't tell which is
    /// its own, so it restores neither.
    @Test func ambiguousCrashMatchRestoresNothing() {
        #expect(WindowIdentity.uniqueMatch(for: zoomed, among: [zoomed, zoomed]) == nil)
        #expect(
            WindowIdentity.uniqueMatch(for: zoomed, among: [zoomed, .init(x: 5, y: 5, width: 10, height: 10)]) == 0)
        #expect(WindowIdentity.uniqueMatch(for: zoomed, among: []) == nil)
    }

    @Test func olderFileWithoutNewKeysStillDecodes() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ghost-tests-\(UUID().uuidString)/curtain.json")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let json = #"{"rules":[{"bundleID":"com.example.private","name":"Private","action":"hideApp"}]}"#
        try Data(json.utf8).write(to: url)
        let loaded = CurtainStore(url: url).load()
        #expect(loaded.rules.map(\.bundleID) == ["com.example.private"])
        #expect(loaded.rules[0].isEnabled)
        #expect(loaded.coverDesktop)
    }

    @Test func unknownActionFallsBackToHiding() throws {
        let data = Data(#"{"rules":[{"bundleID":"a","action":"teleport"}]}"#.utf8)
        let settings = try JSONDecoder().decode(CurtainSettings.self, from: data)
        #expect(settings.rules.first?.action == .hideApp)
        #expect(settings.rules.first?.name == "a")
    }

    @Test func duplicateBundleIDsKeepTheFirst() throws {
        let data = Data(#"{"rules":[{"bundleID":"a","name":"One"},{"bundleID":"a","name":"Two"}]}"#.utf8)
        #expect(try JSONDecoder().decode(CurtainSettings.self, from: data).rules.map(\.name) == ["One"])
    }

    @Test func unreadableFileIsKeptAside() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("ghost-tests-\(UUID().uuidString)/curtain.json")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        #expect(CurtainStore(url: url).load() == .defaults)
        #expect(FileManager.default.fileExists(atPath: url.appendingPathExtension("unreadable").path))
    }
}

@MainActor
struct CurtainDrawRaceTests {
    private func curtain() -> (CurtainController, JournalBox) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ghost-tests-\(UUID().uuidString)")
        let box = JournalBox(store: JournalStore(url: dir.appendingPathComponent("journal.json")))
        let store = CurtainStore(url: dir.appendingPathComponent("curtain.json"))
        store.save(CurtainSettings(rules: [], coverDesktop: false))
        return (CurtainController(journal: box, store: store), box)
    }

    /// A later draw's journal entries survive an earlier draw finishing.
    @Test func journalEntriesOfALaterDrawSurvive() async {
        let (curtain, box) = curtain()
        await curtain.draw(protecting: [])
        curtain.restore()
        let pid = ProcessInfo.processInfo.processIdentifier
        box.update { $0.hiddenApps.append(.init(bundleID: Bundle.main.bundleIdentifier, pid: pid)) }
        try? await Task.sleep(for: .milliseconds(900))
        #expect(box.value.hiddenApps.count == 1)
    }

    @Test func secondDrawWhileDrawnDoesNothing() async {
        let (curtain, _) = curtain()
        await curtain.draw(protecting: [])
        #expect(curtain.isDrawn)
        #expect(await curtain.draw(protecting: []) == 0)
    }
}
