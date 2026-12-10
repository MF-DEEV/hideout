import Foundation
import Testing

@testable import Hideout

/// Regression tests from the M4 review.
struct WatchRegressionTests {
    /// A private app stays in front while its window title changes (new chat, next song, page title
    /// ticking). It's the same thing in front, so it should warn once, not on every title change.
    @Test func privateAppWarnsOnceWhileItsTitleChanges() {
        var t = WatchTracker()
        let slack1 = FrontWindow(bundleID: "com.tinyspeck.slackmacgap", pid: 9, title: "Slack - #general")
        let slack2 = FrontWindow(bundleID: "com.tinyspeck.slackmacgap", pid: 9, title: "Slack - #random")
        #expect(t.update(front: slack1, reason: .privateApp, hideAgain: false) == .warn(.privateApp))
        #expect(t.update(front: slack2, reason: .privateApp, hideAgain: false) == .none)
        #expect(t.update(front: slack1, reason: .privateApp, hideAgain: false) == .none)
    }

    /// Saving a sensitive file in VS Code flips the dirty marker in the title. Same window, so no new sound.
    @Test func sensitiveWindowDoesNotWarnAgainWhenOnlyTheDirtyMarkerChanges() {
        var t = WatchTracker()
        let dirty = FrontWindow(bundleID: "com.microsoft.VSCode", pid: 5, title: "● .env — ghost")
        let saved = FrontWindow(bundleID: "com.microsoft.VSCode", pid: 5, title: ".env — ghost")
        #expect(t.update(front: dirty, reason: .sensitiveTitle, hideAgain: false) == .warn(.sensitiveTitle))
        #expect(t.update(front: saved, reason: .sensitiveTitle, hideAgain: false) == .none)
        #expect(t.update(front: dirty, reason: .sensitiveTitle, hideAgain: false) == .none)
    }

    /// Hide-again: the app is still in front on the next tick (hide not landed / refused) and its title
    /// changed. The user never brought it back, so Hideout must not mark it "allowed" yet.
    @Test func titleChangeBeforeTheHideLandsIsNotTheUserComingBack() {
        var t = WatchTracker()
        let a = FrontWindow(bundleID: "com.apple.MobileSMS", pid: 9, title: "Anna")
        let b = FrontWindow(bundleID: "com.apple.MobileSMS", pid: 9, title: "Bob")
        #expect(t.update(front: a, reason: .privateApp, hideAgain: true) == .warnAndHide(pid: 9))
        _ = t.update(front: b, reason: .privateApp, hideAgain: true)
        #expect(!t.allowed.contains(9))
    }

    /// Controller level: a ticking page title in a private browser plays the sound every second.
    @MainActor
    @Test func tickingTitleInPrivateAppPlaysOneSound() {
        let store = WatchStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-review-\(UUID().uuidString)/watch.json"))
        store.save(.defaults)
        let watch = WatchController(store: store)
        var sounds = 0
        watch.playSound = { sounds += 1 }
        for second in 0..<5 {
            watch.check(
                front: FrontWindow(bundleID: "com.google.Chrome", pid: 7, title: "Session ends in 0:0\(9 - second)"),
                privateBundleIDs: ["com.google.Chrome"], protectedPIDs: [])
        }
        #expect(sounds == 1)
    }
}
