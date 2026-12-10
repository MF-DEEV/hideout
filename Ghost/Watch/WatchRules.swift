import Foundation

struct WatchSettings: Codable, Equatable, Sendable {
    var isEnabled = true
    /// Title fragments that count as sensitive, matched without regard to case.
    var titlePatterns: [String]
    var playSound = true
    /// Hide a private app again as soon as it comes to the front (once per share, see `WatchTracker`).
    var hideAgain = false

    static let defaults = WatchSettings(titlePatterns: [
        ".env", "id_rsa", "id_ed25519", ".pem", "credentials", "secrets", "Passwords", "Private Browsing",
        "Incognito", "InPrivate", "Bank",
    ])

    init(isEnabled: Bool = true, titlePatterns: [String], playSound: Bool = true, hideAgain: Bool = false) {
        self.isEnabled = isEnabled
        self.titlePatterns = titlePatterns
        self.playSound = playSound
        self.hideAgain = hideAgain
    }

    enum CodingKeys: String, CodingKey { case isEnabled, titlePatterns, playSound, hideAgain }

    /// Missing keys fall back to defaults, so an older file still loads.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        titlePatterns =
            try c.decodeIfPresent([String].self, forKey: .titlePatterns) ?? WatchSettings.defaults.titlePatterns
        playSound = try c.decodeIfPresent(Bool.self, forKey: .playSound) ?? true
        hideAgain = try c.decodeIfPresent(Bool.self, forKey: .hideAgain) ?? false
    }
}

/// What's in front right now. The title never leaves memory.
struct FrontWindow: Equatable, Sendable {
    var bundleID: String?
    var pid: Int32
    var title: String
}

enum WatchReason: Equatable, Sendable {
    /// The front app is one of the private apps from the Curtain rules.
    case privateApp
    /// The front window's title contains a sensitive pattern.
    case sensitiveTitle
}

enum WatchMatcher {
    static func reason(
        for front: FrontWindow, privateBundleIDs: Set<String>, patterns: [String]
    ) -> WatchReason? {
        if let bundleID = front.bundleID, privateBundleIDs.contains(bundleID) {
            return .privateApp
        }
        if patterns.contains(where: { !$0.isEmpty && front.title.localizedCaseInsensitiveContains($0) }) {
            return .sensitiveTitle
        }
        return nil
    }
}

/// Decides when to warn, so Ghost warns once per thing that comes to the front instead of
/// every second, and stops fighting the user who keeps going back to an app.
struct WatchTracker: Equatable, Sendable {
    struct Key: Hashable, Sendable {
        var pid: Int32
        var reason: WatchReason
        /// A hash of the title, so two sensitive windows of one app warn separately
        /// without keeping the title.
        var titleHash: Int
    }

    enum Action: Equatable, Sendable {
        case none
        case warn(WatchReason)
        case warnAndHide(pid: Int32)
    }

    private(set) var current: Key?
    private(set) var isAlerting = false
    /// Apps the user brought back after Ghost hid them again. Not hidden again this share.
    private(set) var allowed: Set<Int32> = []
    private var warnedHides: Set<Int32> = []

    mutating func update(front: FrontWindow?, reason: WatchReason?, hideAgain: Bool) -> Action {
        guard let front, let reason else {
            current = nil
            isAlerting = false
            return .none
        }
        let key = Key(pid: front.pid, reason: reason, titleHash: front.title.hashValue)
        guard key != current else { return .none }
        current = key
        isAlerting = true
        if reason == .privateApp, hideAgain, !allowed.contains(front.pid) {
            if warnedHides.contains(front.pid) {
                // Second time back in front after Ghost hid it: the user means it.
                allowed.insert(front.pid)
                return .warn(reason)
            }
            warnedHides.insert(front.pid)
            return .warnAndHide(pid: front.pid)
        }
        return .warn(reason)
    }

    mutating func reset() {
        self = WatchTracker()
    }
}
