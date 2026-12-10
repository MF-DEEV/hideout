import Foundation
import Observation
import os

@Observable
@MainActor
final class AppState {
    private enum Key {
        static let isEnabled = "isEnabled"
        static let finishedOnboarding = "finishedOnboarding"
        static let detectCalls = "detectCalls"
        static let detectRecordings = "detectRecordings"
        static let quietWhileSharing = "quietWhileSharing"
    }

    @ObservationIgnored private let defaults: UserDefaults
    let permissions: PermissionsModel
    @ObservationIgnored let journal: JournalBox
    private(set) var monitor: SharingMonitor!
    let curtain: CurtainController
    let watch: WatchController

    /// Ghost reacts to screen sharing only while this is on.
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Key.isEnabled) }
    }

    /// Set once the user closes onboarding, with or without granting everything.
    var finishedOnboarding: Bool {
        didSet { defaults.set(finishedOnboarding, forKey: Key.finishedOnboarding) }
    }

    var detectCalls: Bool {
        didSet { defaults.set(detectCalls, forKey: Key.detectCalls) }
    }

    var detectRecordings: Bool {
        didSet { defaults.set(detectRecordings, forKey: Key.detectRecordings) }
    }

    var quietWhileSharing: Bool {
        didSet { defaults.set(quietWhileSharing, forKey: Key.quietWhileSharing) }
    }

    init(
        defaults: UserDefaults = .standard,
        permissions: PermissionsModel = PermissionsModel(),
        journal: JournalBox = JournalBox(),
        curtainStore: CurtainStore = CurtainStore(),
        watchStore: WatchStore = WatchStore(),
        signatures: [Signature]? = nil,
        runner: ShortcutRunning = ShortcutsCLI()
    ) {
        self.defaults = defaults
        self.permissions = permissions
        self.journal = journal
        curtain = CurtainController(journal: journal, store: curtainStore)
        watch = WatchController(store: watchStore)
        defaults.register(defaults: [
            Key.isEnabled: true, Key.finishedOnboarding: false, Key.detectCalls: true, Key.detectRecordings: true,
            Key.quietWhileSharing: true,
        ])
        isEnabled = defaults.bool(forKey: Key.isEnabled)
        finishedOnboarding = defaults.bool(forKey: Key.finishedOnboarding)
        detectCalls = defaults.bool(forKey: Key.detectCalls)
        detectRecordings = defaults.bool(forKey: Key.detectRecordings)
        quietWhileSharing = defaults.bool(forKey: Key.quietWhileSharing)

        let loaded = signatures ?? Self.bundledSignatures()
        let matcher = SignatureMatcher(signatures: loaded, ownPID: ProcessInfo.processInfo.processIdentifier)
        let quiet = QuietController(runner: runner, journal: journal)
        monitor = SharingMonitor(matcher: matcher, quiet: quiet, curtain: curtain, watch: watch) { [unowned self] in
            self.monitorSettings
        }
    }

    var monitorSettings: SharingMonitor.Settings {
        var kinds: Set<ShareKind> = []
        if detectCalls { kinds.insert(.call) }
        if detectRecordings { kinds.insert(.recording) }
        return SharingMonitor.Settings(enabled: isEnabled, kinds: kinds, quiet: quietWhileSharing)
    }

    /// Starts detection. Not called in tests.
    func launch() {
        monitor.start(recover: !journal.value.isEmpty)
    }

    /// "Go Ghost": starts manual mode, or ends the share if one is going.
    func toggleGhostMode() async {
        guard isEnabled else { return }
        if monitor.isSharing {
            await monitor.endByUser()
        } else {
            await monitor.setManual(true)
        }
    }

    /// "Hide private apps" from the menu or the hotkey.
    func hidePrivateApps() async {
        guard isEnabled else { return }
        await monitor.drawCurtain()
    }

    private static func bundledSignatures() -> [Signature] {
        do {
            return try SignatureFile.load().signatures
        } catch {
            Logger(subsystem: "io.github.mf-deev.ghost", category: "Detection")
                .fault("signatures.json is missing or broken: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
