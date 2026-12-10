import Foundation
import Testing

@testable import Hideout

struct WatchMatcherTests {
    private let patterns = WatchSettings.defaults.titlePatterns

    @Test(arguments: [
        (".env — ghost", true),
        ("id_rsa.pub", true),
        ("aws credentials", true),
        ("Private Browsing", true),
        ("README.md", false),
        ("", false),
    ])
    func titles(title: String, expected: Bool) {
        let front = FrontWindow(bundleID: "com.apple.TextEdit", pid: 5, title: title)
        #expect(
            (WatchMatcher.reason(for: front, privateBundleIDs: [], patterns: patterns) == .sensitiveTitle) == expected)
    }

    @Test func privateAppWinsOverTitle() {
        let front = FrontWindow(bundleID: "com.apple.MobileSMS", pid: 5, title: ".env")
        #expect(
            WatchMatcher.reason(for: front, privateBundleIDs: ["com.apple.MobileSMS"], patterns: patterns)
                == .privateApp)
    }

    @Test func emptyPatternsMatchNothing() {
        let front = FrontWindow(bundleID: nil, pid: 5, title: "anything")
        #expect(WatchMatcher.reason(for: front, privateBundleIDs: [], patterns: [""]) == nil)
    }
}

struct WatchTrackerTests {
    private let env = FrontWindow(bundleID: "com.apple.TextEdit", pid: 5, title: ".env")
    private let messages = FrontWindow(bundleID: "com.apple.MobileSMS", pid: 9, title: "Chat")

    @Test func warnsOncePerThingInFront() {
        var t = WatchTracker()
        #expect(t.update(front: env, reason: .sensitiveTitle, hideAgain: false) == .warn(.sensitiveTitle))
        #expect(t.update(front: env, reason: .sensitiveTitle, hideAgain: false) == .none)
        #expect(t.isAlerting)
    }

    @Test func clearsWhenSomethingSafeIsInFront() {
        var t = WatchTracker()
        _ = t.update(front: env, reason: .sensitiveTitle, hideAgain: false)
        #expect(t.update(front: messages, reason: nil, hideAgain: false) == .none)
        #expect(!t.isAlerting)
        #expect(t.update(front: env, reason: .sensitiveTitle, hideAgain: false) == .warn(.sensitiveTitle))
    }

    @Test func anotherSensitiveWindowWarnsAgain() {
        var t = WatchTracker()
        _ = t.update(front: env, reason: .sensitiveTitle, hideAgain: false, matched: [".env"])
        let key = FrontWindow(bundleID: "com.apple.TextEdit", pid: 5, title: "id_rsa")
        #expect(
            t.update(front: key, reason: .sensitiveTitle, hideAgain: false, matched: ["id_rsa"])
                == .warn(.sensitiveTitle))
    }

    @Test func hidesAgainOnceThenLetsTheUserHaveIt() {
        var t = WatchTracker()
        #expect(t.update(front: messages, reason: .privateApp, hideAgain: true) == .warnAndHide(pid: 9))
        _ = t.update(front: nil, reason: nil, hideAgain: true)
        #expect(t.update(front: messages, reason: .privateApp, hideAgain: true) == .warn(.privateApp))
        _ = t.update(front: nil, reason: nil, hideAgain: true)
        #expect(t.update(front: messages, reason: .privateApp, hideAgain: true) == .warn(.privateApp))
    }

    @Test func titlesAreNeverHiddenAgain() {
        var t = WatchTracker()
        #expect(t.update(front: env, reason: .sensitiveTitle, hideAgain: true) == .warn(.sensitiveTitle))
    }

    @Test func resetForgetsEverything() {
        var t = WatchTracker()
        _ = t.update(front: messages, reason: .privateApp, hideAgain: true)
        t.reset()
        #expect(t == WatchTracker())
    }
}

@MainActor
struct WatchControllerTests {
    private func controller(_ settings: WatchSettings = .defaults) -> (WatchController, () -> Int) {
        let store = WatchStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-tests-\(UUID().uuidString)/watch.json"))
        store.save(settings)
        let watch = WatchController(store: store)
        var sounds = 0
        watch.playSound = { sounds += 1 }
        return (watch, { sounds })
    }

    @Test func envFileWarnsWithSound() {
        let (watch, sounds) = controller()
        watch.check(
            front: FrontWindow(bundleID: "com.apple.TextEdit", pid: 5, title: ".env"), privateBundleIDs: [],
            protectedPIDs: [])
        #expect(watch.isAlerting)
        #expect(sounds() == 1)
    }

    @Test func soundCanBeOff() {
        var settings = WatchSettings.defaults
        settings.playSound = false
        let (watch, sounds) = controller(settings)
        watch.check(front: FrontWindow(bundleID: nil, pid: 5, title: ".env"), privateBundleIDs: [], protectedPIDs: [])
        #expect(watch.isAlerting)
        #expect(sounds() == 0)
    }

    @Test func sharingAppIsNotPrivateButItsTitlesStillCount() {
        let (watch, _) = controller()
        let whatsApp = FrontWindow(bundleID: "net.whatsapp.WhatsApp", pid: 7, title: "Call")
        watch.check(front: whatsApp, privateBundleIDs: ["net.whatsapp.WhatsApp"], protectedPIDs: [7])
        #expect(!watch.isAlerting)
        let bank = FrontWindow(bundleID: "com.google.Chrome", pid: 8, title: "My Bank")
        watch.check(front: bank, privateBundleIDs: [], protectedPIDs: [8])
        #expect(watch.isAlerting)
    }

    @Test func hideAgainReturnsThePID() {
        var settings = WatchSettings.defaults
        settings.hideAgain = true
        let (watch, _) = controller(settings)
        let pid = watch.check(
            front: FrontWindow(bundleID: "com.apple.MobileSMS", pid: 9, title: ""),
            privateBundleIDs: ["com.apple.MobileSMS"], protectedPIDs: [])
        #expect(pid == 9)
    }

    @Test func disabledNeverAlerts() {
        var settings = WatchSettings.defaults
        settings.isEnabled = false
        let (watch, sounds) = controller(settings)
        watch.check(front: FrontWindow(bundleID: nil, pid: 5, title: ".env"), privateBundleIDs: [], protectedPIDs: [])
        #expect(!watch.isAlerting)
        #expect(sounds() == 0)
    }

    @Test func olderSettingsFileStillLoads() throws {
        let data = Data(#"{"titlePatterns":["secret"]}"#.utf8)
        let settings = try JSONDecoder().decode(WatchSettings.self, from: data)
        #expect(settings.titlePatterns == ["secret"])
        #expect(settings.isEnabled && settings.playSound && !settings.hideAgain)
    }
}

@MainActor
struct WatchGatingTests {
    @Test func hideAgainNeedsPermissionFromTheMonitor() {
        var settings = WatchSettings.defaults
        settings.hideAgain = true
        let store = WatchStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-tests-\(UUID().uuidString)/watch.json"))
        store.save(settings)
        let watch = WatchController(store: store)
        watch.playSound = {}
        let pid = watch.check(
            front: FrontWindow(bundleID: "com.apple.MobileSMS", pid: 9, title: ""),
            privateBundleIDs: ["com.apple.MobileSMS"], protectedPIDs: [], allowHideAgain: false)
        #expect(pid == nil)
        #expect(watch.isAlerting)
    }

    @Test func turningWatchOffForgetsTheTracker() {
        let store = WatchStore(
            url: FileManager.default.temporaryDirectory
                .appendingPathComponent("ghost-tests-\(UUID().uuidString)/watch.json"))
        store.save(.defaults)
        let watch = WatchController(store: store)
        var sounds = 0
        watch.playSound = { sounds += 1 }
        let env = FrontWindow(bundleID: nil, pid: 5, title: ".env")
        watch.check(front: env, privateBundleIDs: [], protectedPIDs: [])
        watch.updateSettings { $0.isEnabled = false }
        watch.check(front: env, privateBundleIDs: [], protectedPIDs: [])
        watch.updateSettings { $0.isEnabled = true }
        watch.check(front: env, privateBundleIDs: [], protectedPIDs: [])
        #expect(sounds == 2)
    }
}
