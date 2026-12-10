import Foundation
import Testing

@testable import Ghost

@MainActor
struct AppStateTests {
    private func freshDefaults() -> UserDefaults {
        let name = "ghost-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func defaultsToOnAndNotOnboarded() {
        let state = AppState(defaults: freshDefaults())
        #expect(state.isEnabled)
        #expect(!state.finishedOnboarding)
    }

    @Test func persistsChanges() {
        let defaults = freshDefaults()
        let state = AppState(defaults: defaults)
        state.isEnabled = false
        state.finishedOnboarding = true
        let reloaded = AppState(defaults: defaults)
        #expect(!reloaded.isEnabled)
        #expect(reloaded.finishedOnboarding)
    }
}
