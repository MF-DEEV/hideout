import AppKit
import ApplicationServices
import CoreGraphics

/// Status of one thing Hideout needs from the system.
enum PermissionStatus: Equatable, Sendable {
    case granted
    /// Granted in System Settings, but Hideout has to restart before it takes effect.
    case needsRelaunch
    case missing
    /// Not checked yet.
    case unknown

    var isGranted: Bool { self == .granted }
}

enum Permission: String, CaseIterable, Identifiable, Sendable {
    case screenRecording
    case accessibility
    case focusShortcuts

    var id: String { rawValue }
}

enum ScreenRecordingCheck {
    /// Reads the window list for proof of the Screen Recording grant.
    ///
    /// Without the grant, `kCGWindowName` is empty for every window owned by another app,
    /// so one titled window from another app proves the grant. Returns `nil` when the list
    /// has no window that could carry a title (nothing to judge by).
    static func evidence(in windows: [WindowInfo], ownPID: Int32) -> Bool? {
        let candidates = windows.filter { $0.ownerPID != ownPID && $0.ownerName != "Window Server" }
        guard !candidates.isEmpty else { return nil }
        return candidates.contains { !($0.name ?? "").isEmpty }
    }

    /// Combines the window list evidence with `CGPreflightScreenCaptureAccess()`.
    ///
    /// The preflight answer turns true as soon as the user flips the switch, but the window
    /// list only shows titles after Hideout restarts. A stale grant left by an older signature
    /// looks the same, and a restart (or toggling the switch) fixes both.
    static func status(evidence: Bool?, preflight: Bool) -> PermissionStatus {
        switch (evidence, preflight) {
        case (true?, _): .granted
        case (false?, true): .needsRelaunch
        case (false?, false): .missing
        case (nil, true): .granted
        case (nil, false): .missing
        }
    }

    static func current() -> PermissionStatus {
        let pid = ProcessInfo.processInfo.processIdentifier
        return status(
            evidence: evidence(in: WindowList.snapshot(), ownPID: pid), preflight: CGPreflightScreenCaptureAccess())
    }

    /// Adds Hideout to the Screen Recording list and shows the system prompt once.
    static func request() {
        _ = CGRequestScreenCaptureAccess()
    }
}

enum AccessibilityCheck {
    static func current() -> PermissionStatus {
        AXIsProcessTrusted() ? .granted : .missing
    }

    /// Adds Hideout to the Accessibility list and shows the system prompt.
    static func request() {
        let key = "AXTrustedCheckOptionPrompt" as CFString
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }
}

enum SystemSettingsPane {
    static func url(for permission: Permission) -> URL? {
        switch permission {
        case .screenRecording:
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")
        case .accessibility:
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        case .focusShortcuts:
            nil
        }
    }
}
