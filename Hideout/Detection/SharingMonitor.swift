import AppKit
import Foundation
import Observation
import os

/// Polls the system once a second, keeps the sharing session and tells Quiet what to do.
/// M0 measured about 4 ms per poll and 0.2% CPU, so there's no need for anything event driven.
@Observable
@MainActor
final class SharingMonitor {
    struct Settings: Equatable {
        var enabled = true
        var kinds: Set<ShareKind> = Set(ShareKind.allCases)
        var quiet = true
    }

    private(set) var session = SharingSession()
    private(set) var lastObservation = ShareObservation()
    /// Every process seen sharing during this session. Curtain never hides them.
    private(set) var sharingPIDs: Set<Int32> = []

    var isSharing: Bool { session.isSharing }

    @ObservationIgnored private let matcher: SignatureMatcher
    @ObservationIgnored private let quiet: QuietController
    @ObservationIgnored private let curtain: CurtainController?
    @ObservationIgnored private let watch: WatchController?
    @ObservationIgnored private let settings: @MainActor () -> Settings
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var polling = false
    @ObservationIgnored private var recoveryDeadline: Date?
    /// Apps in front when manual mode was turned on. Protected from Curtain in manual mode.
    @ObservationIgnored private var manualFrontPIDs: Set<Int32> = []
    @ObservationIgnored private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Detection")

    init(
        matcher: SignatureMatcher, quiet: QuietController, curtain: CurtainController? = nil,
        watch: WatchController? = nil, settings: @escaping @MainActor () -> Settings
    ) {
        self.matcher = matcher
        self.quiet = quiet
        self.curtain = curtain
        self.watch = watch
        self.settings = settings
    }

    /// Starts polling. If the journal says Hideout left something changed (a crash or force quit),
    /// Hideout waits a few seconds: a share that's still going keeps it, otherwise it's undone.
    func start(recover: Bool) {
        if recover { recoveryDeadline = Date().addingTimeInterval(3) }
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        timer?.tolerance = 0.1
        poll()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        guard !polling else { return }
        polling = true
        Task {
            await tick()
            polling = false
        }
    }

    func tick() async {
        let now = Date()
        if let deadline = recoveryDeadline, now >= deadline, !session.isSharing {
            recoveryDeadline = nil
            logger.info("Undoing changes left by the last run")
            curtain?.restore()
            await quiet.sharingEnded()
        }
        guard settings().enabled else {
            if let transition = session.reset() { await handle(transition) }
            return
        }
        let snapshot = await takeSnapshot()
        // The switch may have flipped while the snapshot was taken.
        let current = settings()
        guard current.enabled else { return }
        let observation = matcher.observe(snapshot, kinds: current.kinds)
        lastObservation = observation
        if session.isSharing || !observation.sharing.isEmpty {
            sharingPIDs.formUnion(observation.sharingPIDs)
        }
        if let transition = session.update(observation, at: snapshot.time) {
            await handle(transition)
        }
        if session.isSharing {
            checkFront(snapshot.front)
        }
        if session.isSharing, recoveryDeadline != nil {
            // A share that's still going after a crash keeps what Hideout turned on.
            recoveryDeadline = nil
        }
    }

    /// "Start Hideout": manual mode on or off.
    func setManual(_ on: Bool) async {
        if on, let front = NSWorkspace.shared.frontmostApplication?.processIdentifier,
            front != ProcessInfo.processInfo.processIdentifier
        {
            manualFrontPIDs.insert(front)
        }
        if let transition = session.setManual(on, at: Date()) { await handle(transition) }
    }

    /// Watch: warn when something private comes to the front, and hide it again if asked to.
    private func checkFront(_ front: FrontWindow?) {
        guard let watch, let curtain else { return }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let visible = front.flatMap { $0.pid == ownPID ? nil : $0 }
        let privateIDs = Set(
            curtain.settings.rules.filter { $0.isEnabled && $0.action == .hideApp }.map(\.bundleID))
        let allowHideAgain = curtain.isDrawn && !session.sources.isEmpty
        if let pid = watch.check(
            front: visible, privateBundleIDs: privateIDs, protectedPIDs: protectedPIDs(),
            allowHideAgain: allowHideAgain)
        {
            curtain.hideAgain(pid: pid)
        }
    }

    /// The sharing apps, plus in manual mode the apps that were in front when Start Hideout was pressed.
    private func protectedPIDs() -> Set<Int32> {
        var protected = sharingPIDs.union(lastObservation.sharingPIDs)
        if session.sources.isEmpty { protected.formUnion(manualFrontPIDs) }
        return protected
    }

    /// "Hide private apps": hides what the Curtain rules name, never the sharing apps.
    func drawCurtain() async {
        guard session.isSharing, let curtain, !curtain.isDrawn else { return }
        var protected = protectedPIDs()
        if session.sources.isEmpty {
            // Manual mode: Hideout can't see which app shares (a WhatsApp or Signal call, say).
            // Protect the app in front now too.
            if let front = NSWorkspace.shared.frontmostApplication?.processIdentifier { protected.insert(front) }
        }
        await curtain.draw(protecting: protected)
    }

    /// The user ends the share by hand (menu or shortcut).
    func endByUser() async {
        if let transition = session.endByUser() { await handle(transition) }
    }

    /// Called while quitting: undo everything before the process exits.
    func restoreForQuit() {
        stop()
        curtain?.restore()
        quiet.restoreNow()
    }

    private func handle(_ transition: SharingSession.Transition) async {
        switch transition {
        case .started:
            logger.info("Sharing started")
            // Private apps go first: they're what the call shouldn't see, even for a second.
            if curtain?.settings.hideWhenSharingStarts == true {
                await drawCurtain()
            }
            if settings().quiet {
                await quiet.sharingStarted(focusAlreadyOn: lastObservation.focusOn)
            }
        case .ended:
            logger.info("Sharing ended")
            sharingPIDs = []
            manualFrontPIDs = []
            watch?.reset()
            curtain?.restore()
            await quiet.sharingEnded()
        }
    }

    private func takeSnapshot() async -> SystemSnapshot {
        let argumentNames = matcher.processNamesNeedingArguments
        let apps = AXWindowTitles.runningApps(named: matcher.accessibilityOwners)
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let frontApp =
            session.isSharing && watch?.settings.isEnabled == true
            ? FrontWindowReader.frontApp().flatMap { $0.pid == ownPID ? nil : $0 } : nil
        return await Task.detached(priority: .utility) {
            SystemSnapshot(
                time: Date(),
                windows: WindowList.snapshot(),
                processes: ProcessList.snapshot(argumentsFor: argumentNames),
                axTitles: AXWindowTitles.snapshot(apps: apps),
                front: frontApp.map { FrontWindowReader.read(pid: $0.pid, bundleID: $0.bundleID) })
        }.value
    }
}
