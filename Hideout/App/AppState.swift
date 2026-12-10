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
        static let showInMenuBar = "showInMenuBar"
        static let showInNotch = "showInNotch"
        static let hideEverywhere = "hideEverywhere"
    }

    @ObservationIgnored private let defaults: UserDefaults
    let permissions: PermissionsModel
    @ObservationIgnored let journal: JournalBox
    private(set) var monitor: SharingMonitor!
    let curtain: CurtainController
    let watch: WatchController

    /// Hideout reacts to screen sharing only while this is on.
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

    /// Where Hideout shows up. Menu bar and notch combine; "nowhere" turns both off and leaves the
    /// hotkeys (and a reopen from Finder for Settings).
    var showInMenuBar: Bool {
        didSet { defaults.set(showInMenuBar, forKey: Key.showInMenuBar) }
    }

    var showInNotch: Bool {
        didSet {
            defaults.set(showInNotch, forKey: Key.showInNotch)
            applySurfaces()
        }
    }

    var hideEverywhere: Bool {
        didSet {
            defaults.set(hideEverywhere, forKey: Key.hideEverywhere)
            applySurfaces()
        }
    }

    /// Bound to the menu bar item. macOS sets it to false if the user ⌘-drags the item away.
    /// SwiftUI also writes back the value it was given, so a `false` caused by "nowhere" must
    /// not turn the menu bar setting off.
    var menuBarInserted: Bool {
        get { showInMenuBar && !hideEverywhere }
        set {
            guard !hideEverywhere, newValue != showInMenuBar else { return }
            showInMenuBar = newValue
        }
    }

    let notch = NotchController()

    /// No surface is on, whether through "nowhere" or by turning both off.
    var hasNoSurface: Bool { hideEverywhere || (!showInMenuBar && !showInNotch) }
    @ObservationIgnored private var launched = false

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
            Key.quietWhileSharing: true, Key.showInMenuBar: true, Key.showInNotch: false, Key.hideEverywhere: false,
        ])
        isEnabled = defaults.bool(forKey: Key.isEnabled)
        finishedOnboarding = defaults.bool(forKey: Key.finishedOnboarding)
        detectCalls = defaults.bool(forKey: Key.detectCalls)
        detectRecordings = defaults.bool(forKey: Key.detectRecordings)
        quietWhileSharing = defaults.bool(forKey: Key.quietWhileSharing)
        showInMenuBar = defaults.bool(forKey: Key.showInMenuBar)
        showInNotch = defaults.bool(forKey: Key.showInNotch)
        hideEverywhere = defaults.bool(forKey: Key.hideEverywhere)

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
        launched = true
        notch.attach(self)
        applySurfaces()
        monitor.start(recover: !journal.value.isEmpty)
    }

    /// Shows or hides the notch to match the settings. The menu bar item follows `menuBarInserted`.
    func applySurfaces() {
        guard launched else { return }
        if showInNotch && !hideEverywhere {
            notch.show()
        } else {
            notch.hide()
        }
    }

    /// "Start Hideout": starts manual mode, or ends the share if one is going.
    func toggleHideout() async {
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
