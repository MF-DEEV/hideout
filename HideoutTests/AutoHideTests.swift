import Foundation
import Testing

@testable import Hideout

/// Hide Private Apps runs by itself when a share starts (or Start Hideout is pressed).
@MainActor
struct AutoHideTests {
    private func setUp(hide: Bool) -> (SharingMonitor, CurtainController) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ghost-tests-\(UUID().uuidString)")
        let box = JournalBox(store: JournalStore(url: dir.appendingPathComponent("journal.json")))
        let store = CurtainStore(url: dir.appendingPathComponent("curtain.json"))
        // No rules and no desktop cover: drawing touches nothing on this Mac.
        store.save(CurtainSettings(rules: [], coverDesktop: false, hideWhenSharingStarts: hide))
        let curtain = CurtainController(journal: box, store: store)
        let monitor = SharingMonitor(
            matcher: SignatureMatcher(signatures: [], ownPID: 1),
            quiet: QuietController(runner: FakeRunner(), journal: box),
            curtain: curtain
        ) { SharingMonitor.Settings() }
        return (monitor, curtain)
    }

    @Test func hidesAsSoonAsSharingStarts() async {
        let (monitor, curtain) = setUp(hide: true)
        #expect(!curtain.isDrawn)
        await monitor.setManual(true)
        #expect(monitor.isSharing)
        #expect(curtain.isDrawn)
        await monitor.setManual(false)
        #expect(!curtain.isDrawn)
    }

    @Test func waitsForTheButtonWhenTurnedOff() async {
        let (monitor, curtain) = setUp(hide: false)
        await monitor.setManual(true)
        #expect(monitor.isSharing)
        #expect(!curtain.isDrawn)
        await monitor.drawCurtain()
        #expect(curtain.isDrawn)
        await monitor.setManual(false)
        #expect(!curtain.isDrawn)
    }

    @Test func showHiddenAppsDuringAShareIsNotUndone() async {
        let (monitor, curtain) = setUp(hide: true)
        await monitor.setManual(true)
        curtain.restore()
        // Still sharing: nothing hides the apps again by itself.
        await monitor.tick()
        #expect(!curtain.isDrawn)
        await monitor.setManual(false)
    }

    @Test func settingsFromBeforeTheOptionTurnItOn() throws {
        let old = Data(#"{"rules":[],"coverDesktop":false}"#.utf8)
        let settings = try JSONDecoder().decode(CurtainSettings.self, from: old)
        #expect(settings.hideWhenSharingStarts)
        #expect(!settings.coverDesktop)
    }

    @Test func turningItOffIsSaved() throws {
        var settings = CurtainSettings(rules: [])
        settings.hideWhenSharingStarts = false
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(CurtainSettings.self, from: data).hideWhenSharingStarts == false)
        #expect(CurtainSettings.defaults.hideWhenSharingStarts)
    }
}
