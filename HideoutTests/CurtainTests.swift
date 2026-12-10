import Foundation
import Testing

@testable import Hideout

struct CurtainPlanTests {
    private let messages = CurtainRule(bundleID: "com.apple.MobileSMS", name: "Messages", action: .hideApp)
    private let whatsApp = CurtainRule(bundleID: "net.whatsapp.WhatsApp", name: "WhatsApp", action: .hideApp)
    private let safari = CurtainRule(
        bundleID: "com.apple.Safari", name: "Safari", action: .minimizeMatching, titlePatterns: ["Private Browsing"])

    @Test func hidesVisibleAppsOnTheList() {
        let running = [
            CurtainApp(bundleID: "com.apple.MobileSMS", pid: 10, isHidden: false),
            CurtainApp(bundleID: "com.apple.finder", pid: 11, isHidden: false),
        ]
        let plan = CurtainPlan.make(rules: [messages], running: running, protectedPIDs: [])
        #expect(plan.appsToHide.map(\.pid) == [10])
    }

    @Test func neverHidesTheSharingApp() {
        let running = [CurtainApp(bundleID: "net.whatsapp.WhatsApp", pid: 20, isHidden: false)]
        let plan = CurtainPlan.make(rules: [whatsApp], running: running, protectedPIDs: [20])
        #expect(plan.appsToHide.isEmpty)
    }

    @Test func leavesAppsTheUserHidAlone() {
        let running = [CurtainApp(bundleID: "com.apple.MobileSMS", pid: 10, isHidden: true)]
        #expect(CurtainPlan.make(rules: [messages], running: running, protectedPIDs: []).appsToHide.isEmpty)
    }

    @Test func disabledRulesDoNothing() {
        var rule = messages
        rule.isEnabled = false
        let running = [CurtainApp(bundleID: "com.apple.MobileSMS", pid: 10, isHidden: false)]
        #expect(CurtainPlan.make(rules: [rule], running: running, protectedPIDs: []).appsToHide.isEmpty)
    }

    @Test func browsersAreSearchedNotHidden() {
        let running = [CurtainApp(bundleID: "com.apple.Safari", pid: 30, isHidden: false)]
        let plan = CurtainPlan.make(rules: [safari], running: running, protectedPIDs: [])
        #expect(plan.appsToHide.isEmpty)
        #expect(plan.appsToSearch.map(\.app.pid) == [30])
    }

    @Test func sharingBrowserIsNotSearchedEither() {
        let running = [CurtainApp(bundleID: "com.apple.Safari", pid: 30, isHidden: false)]
        #expect(CurtainPlan.make(rules: [safari], running: running, protectedPIDs: [30]).appsToSearch.isEmpty)
    }

    @Test func everyInstanceOfAnAppIsHidden() {
        let running = [
            CurtainApp(bundleID: "net.whatsapp.WhatsApp", pid: 20, isHidden: false),
            CurtainApp(bundleID: "net.whatsapp.WhatsApp", pid: 21, isHidden: false),
        ]
        #expect(
            CurtainPlan.make(rules: [whatsApp], running: running, protectedPIDs: [21]).appsToHide.map(\.pid) == [20])
    }

    @Test(arguments: [
        ("Bank of Somewhere - Login", true),
        ("Private Browsing", true),
        ("mbank – Twoje konto", true),
        ("Google Docs", false),
        ("", false),
    ])
    func titlePatternsIgnoreCase(title: String, expected: Bool) {
        let rule = CurtainRule(
            bundleID: "x", name: "x", action: .minimizeMatching, titlePatterns: CurtainSettings.browserPatterns)
        #expect(rule.matchesTitle(title) == expected)
    }

    @Test func emptyPatternMatchesNothing() {
        let rule = CurtainRule(bundleID: "x", name: "x", action: .minimizeMatching, titlePatterns: [""])
        #expect(!rule.matchesTitle("anything"))
    }
}

struct WindowIdentityTests {
    private func window(_ number: Int, pid: Int32, layer: Int = 0, x: Double, y: Double, w: Double, h: Double)
        -> WindowInfo
    {
        WindowInfo(
            number: number, ownerName: "App", ownerPID: pid, bundleID: nil, name: nil, layer: layer, alpha: 1,
            onScreen: true, sharingState: 1, x: x, y: y, width: w, height: h)
    }

    @Test func matchesByFrameAndPID() {
        let windows = [
            window(1, pid: 5, x: 0, y: 25, w: 800, h: 600),
            window(2, pid: 5, x: 100, y: 125, w: 800, h: 600),
            window(3, pid: 6, x: 100, y: 125, w: 800, h: 600),
        ]
        let frame = CGRect(x: 100, y: 125, width: 800, height: 600)
        #expect(WindowIdentity.number(forFrame: frame, pid: 5, in: windows) == 2)
        #expect(WindowIdentity.number(forFrame: frame, pid: 6, in: windows) == 3)
    }

    @Test func toleratesHalfPointRounding() {
        let windows = [window(7, pid: 5, x: 100.5, y: 125, w: 799.5, h: 600)]
        #expect(
            WindowIdentity.number(forFrame: CGRect(x: 100, y: 125, width: 800, height: 600), pid: 5, in: windows) == 7)
    }

    @Test func ignoresOtherLayers() {
        let windows = [window(8, pid: 5, layer: 25, x: 0, y: 0, w: 10, h: 10)]
        #expect(WindowIdentity.number(forFrame: CGRect(x: 0, y: 0, width: 10, height: 10), pid: 5, in: windows) == nil)
    }
}

struct CurtainStoreTests {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ghost-tests-\(UUID().uuidString)/curtain.json")
    }

    @Test func missingFileGivesDefaults() {
        #expect(CurtainStore(url: tempURL()).load() == .defaults)
    }

    @Test func roundTrip() {
        let store = CurtainStore(url: tempURL())
        var settings = CurtainSettings.defaults
        settings.coverDesktop = false
        settings.rules.removeFirst()
        store.save(settings)
        #expect(store.load() == settings)
    }

    @Test func defaultsCoverThePlan() {
        let ids = Set(CurtainSettings.defaults.rules.map(\.bundleID))
        for id in ["com.apple.MobileSMS", "com.apple.mail", "com.apple.Passwords", "com.apple.Photos"] {
            #expect(ids.contains(id))
        }
        #expect(ids.count == CurtainSettings.defaults.rules.count)
    }
}

@MainActor
struct CurtainControllerTests {
    @Test func startsDrawnWhenTheJournalListsHiddenApps() {
        let box = JournalBox(
            store: JournalStore(
                url: FileManager.default.temporaryDirectory
                    .appendingPathComponent("ghost-tests-\(UUID().uuidString)/journal.json")))
        box.update { $0.hiddenApps = [.init(bundleID: "com.example", pid: 999_999)] }
        let curtain = CurtainController(
            journal: box,
            store: CurtainStore(
                url: FileManager.default.temporaryDirectory
                    .appendingPathComponent("ghost-tests-\(UUID().uuidString)/curtain.json")))
        #expect(curtain.isDrawn)
        curtain.restore()
        #expect(!curtain.isDrawn)
        #expect(box.value.hiddenApps.isEmpty)
    }
}

struct SharingPIDTests {
    @Test func chromeBarOwnerIsProtected() throws {
        let m = SignatureMatcher(signatures: try SignatureFile.load().signatures, ownPID: 1)
        let frame = try #require(
            try Fixtures.frames("chrome-test-screen").first {
                m.observe(SystemSnapshot(time: .now, windows: $0.windows, processes: $0.processes)).sharing
                    .contains("chromium-bar")
            })
        let observation = m.observe(SystemSnapshot(time: .now, windows: frame.windows, processes: frame.processes))
        let chromePIDs = Set(frame.windows.filter { $0.ownerName == "Google Chrome" }.map(\.ownerPID))
        #expect(!observation.sharingPIDs.isEmpty)
        #expect(observation.sharingPIDs.isSubset(of: chromePIDs))
    }
}
