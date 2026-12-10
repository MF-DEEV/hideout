import Foundation

/// One look at the system: what's on screen, what runs, what Accessibility shows.
struct SystemSnapshot: Sendable {
    var time: Date
    var windows: [WindowInfo]
    var processes: [RunningProcess]
    var axTitles: [AXWindowTitle] = []
    /// The app and window in front. Only read while sharing.
    var front: FrontWindow?
}

/// What one snapshot says about sharing. Holds no state; `SharingSession` adds time.
struct ShareObservation: Equatable, Sendable {
    /// Signatures that show an ongoing share right now.
    var sharing: Set<String> = []
    /// Signatures that would keep an ongoing share alive but can't start one
    /// (a hidden Chrome bar while the capture indicator is on).
    var holding: Set<String> = []
    /// Processes doing the sharing (window owners, the shared tab's browser, the recorder).
    /// Curtain never hides them.
    var sharingPIDs: Set<Int32> = []
    /// Share pickers that are open.
    var pickers: Set<String> = []
    /// Control Centre's `AudioVideoModule` is on screen (screen, camera or microphone capture).
    var captureIndicator = false
    /// Control Centre's `FocusModes` is on screen: some Focus is on.
    var focusOn = false
    /// Titles of other apps' windows are readable (Screen Recording works).
    var titlesVisible = true
}

struct SignatureMatcher: Sendable {
    let signatures: [Signature]
    let ownPID: Int32

    /// Process names whose arguments the matcher needs.
    var processNamesNeedingArguments: Set<String> {
        Set(signatures.compactMap(\.process).filter { $0.flag != nil }.flatMap(\.names))
    }

    /// App names whose Accessibility window titles the matcher needs.
    var accessibilityOwners: Set<String> {
        Set(signatures.compactMap(\.accessibility).flatMap(\.owners))
    }

    func observe(_ snapshot: SystemSnapshot, kinds: Set<ShareKind> = Set(ShareKind.allCases)) -> ShareObservation {
        var observation = ShareObservation()
        let controlCentre = snapshot.windows.filter { $0.ownerName == "Control Centre" && $0.onScreen }
        observation.captureIndicator = controlCentre.contains { $0.name == "AudioVideoModule" }
        observation.focusOn = controlCentre.contains { $0.name == "FocusModes" }
        observation.titlesVisible = ScreenRecordingCheck.evidence(in: snapshot.windows, ownPID: ownPID) != false

        for signature in signatures where kinds.contains(signature.kind) {
            var onScreen = false
            var offScreen = false
            var pids: Set<Int32> = []
            if let rule = signature.window {
                for window in snapshot.windows where rule.matches(window) {
                    if window.onScreen { onScreen = true } else { offScreen = true }
                    pids.insert(window.ownerPID)
                }
            }
            if let rule = signature.process {
                for process in snapshot.processes where rule.matches(process) {
                    onScreen = true
                    pids.insert(process.pid)
                }
            }
            if let rule = signature.accessibility {
                for title in snapshot.axTitles where rule.matches(title) {
                    onScreen = true
                    pids.insert(title.pid)
                }
            }

            switch signature.role {
            case .picker:
                if onScreen { observation.pickers.insert(signature.id) }
            case .sharing:
                if onScreen {
                    observation.sharing.insert(signature.id)
                    observation.sharingPIDs.formUnion(pids)
                } else if offScreen, signature.whenOffScreen == .holdWhileCaptureIndicator,
                    observation.captureIndicator
                {
                    observation.holding.insert(signature.id)
                    observation.sharingPIDs.formUnion(pids)
                }
            }
        }
        return observation
    }
}
