import AppKit
import Observation

/// Live status of everything Hideout asks for. Onboarding and Settings watch it.
@Observable
@MainActor
final class PermissionsModel {
    private(set) var screenRecording: PermissionStatus = .unknown
    private(set) var accessibility: PermissionStatus = .unknown
    private(set) var focusShortcuts: PermissionStatus = .unknown
    private(set) var missingShortcuts: [String] = FocusShortcuts.names

    /// True while Hideout quits to restart, so closing windows doesn't count as the user's choice.
    private(set) var isRelaunching = false

    private var watchers = 0
    private var timer: Timer?
    private var ticks = 0
    private var checkingShortcuts = false

    var allGranted: Bool {
        screenRecording.isGranted && accessibility.isGranted && focusShortcuts.isGranted
    }

    func status(of permission: Permission) -> PermissionStatus {
        switch permission {
        case .screenRecording: screenRecording
        case .accessibility: accessibility
        case .focusShortcuts: focusShortcuts
        }
    }

    func refresh() {
        screenRecording = ScreenRecordingCheck.current()
        accessibility = AccessibilityCheck.current()
        refreshShortcuts()
    }

    func refreshShortcuts() {
        guard !checkingShortcuts else { return }
        checkingShortcuts = true
        Task {
            let missing = await FocusShortcuts.missingNames()
            checkingShortcuts = false
            if let missing {
                missingShortcuts = missing
                focusShortcuts = missing.isEmpty ? .granted : .missing
            } else {
                focusShortcuts = .unknown
            }
        }
    }

    /// Polls once a second while at least one window that shows the status is open.
    /// System Settings has no change notification for these grants.
    func beginWatching() {
        watchers += 1
        refresh()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func endWatching() {
        watchers = max(0, watchers - 1)
        guard watchers == 0 else { return }
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        ticks += 1
        screenRecording = ScreenRecordingCheck.current()
        accessibility = AccessibilityCheck.current()
        if ticks.isMultiple(of: 3) {
            refreshShortcuts()
        }
    }

    func request(_ permission: Permission) {
        switch permission {
        case .screenRecording:
            ScreenRecordingCheck.request()
            openSettings(for: permission)
        case .accessibility:
            AccessibilityCheck.request()
            openSettings(for: permission)
        case .focusShortcuts:
            FocusShortcuts.install(only: missingShortcuts)
        }
    }

    func openSettings(for permission: Permission) {
        guard let url = SystemSettingsPane.url(for: permission) else { return }
        NSWorkspace.shared.open(url)
    }

    /// Starts a fresh copy of Hideout and quits this one. Screen Recording only applies after a restart.
    func relaunch() {
        isRelaunching = true
        let path = Bundle.main.bundlePath
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "sleep 0.5; /usr/bin/open -n \"$0\"", path]
        try? process.run()
        NSApp.terminate(nil)
    }
}
