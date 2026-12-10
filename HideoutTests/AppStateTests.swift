import Foundation
import Testing

@testable import Hideout

@MainActor
struct AppStateTests {
    private func freshDefaults() -> UserDefaults {
        let name = "ghost-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func tempJournal() -> JournalBox {
        JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory
                    .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json")))
    }

    @Test func defaultsToOnAndNotOnboarded() {
        let state = AppState(defaults: freshDefaults(), journal: tempJournal(), signatures: [])
        #expect(state.isEnabled)
        #expect(!state.finishedOnboarding)
        #expect(state.monitorSettings == SharingMonitor.Settings())
    }

    @Test func kindsFollowToggles() {
        let state = AppState(defaults: freshDefaults(), journal: tempJournal(), signatures: [])
        state.detectRecordings = false
        #expect(state.monitorSettings.kinds == [.call])
        state.isEnabled = false
        #expect(!state.monitorSettings.enabled)
    }

    @Test func persistsChanges() {
        let defaults = freshDefaults()
        let state = AppState(defaults: defaults, journal: tempJournal(), signatures: [])
        state.isEnabled = false
        state.finishedOnboarding = true
        let reloaded = AppState(defaults: defaults, journal: tempJournal(), signatures: [])
        #expect(!reloaded.isEnabled)
        #expect(reloaded.finishedOnboarding)
    }
}
