import Foundation
import os

/// What Hideout does with one app when the user asks it to hide private apps.
struct CurtainRule: Codable, Equatable, Hashable, Identifiable, Sendable {
    enum Action: String, Codable, Sendable, CaseIterable {
        /// Hide the whole app (`NSRunningApplication.hide()`). Needs no permission.
        case hideApp
        /// Minimize only the windows whose title contains one of `titlePatterns` (Accessibility).
        case minimizeMatching
    }

    var id: String { bundleID }
    var bundleID: String
    var name: String
    var action: Action
    var titlePatterns: [String] = []
    var isEnabled = true

    init(bundleID: String, name: String, action: Action, titlePatterns: [String] = [], isEnabled: Bool = true) {
        self.bundleID = bundleID
        self.name = name
        self.action = action
        self.titlePatterns = titlePatterns
        self.isEnabled = isEnabled
    }

    enum CodingKeys: String, CodingKey { case bundleID, name, action, titlePatterns, isEnabled }

    /// Missing keys fall back to defaults, so an older or hand-edited file still loads.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        bundleID = try c.decode(String.self, forKey: .bundleID)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? bundleID
        action = (try? c.decodeIfPresent(Action.self, forKey: .action)) ?? .hideApp
        titlePatterns = try c.decodeIfPresent([String].self, forKey: .titlePatterns) ?? []
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
    }

    /// Case-insensitive title match for `minimizeMatching`.
    func matchesTitle(_ title: String) -> Bool {
        titlePatterns.contains { !$0.isEmpty && title.localizedCaseInsensitiveContains($0) }
    }
}

struct CurtainSettings: Codable, Equatable, Sendable {
    var rules: [CurtainRule]
    /// Cover the desktop icons with a picture of the wallpaper while hidden.
    var coverDesktop = true
    /// Hide the private apps by itself when a share starts (or Start Hideout is pressed),
    /// without waiting for Hide Private Apps.
    var hideWhenSharingStarts = true

    init(rules: [CurtainRule], coverDesktop: Bool = true, hideWhenSharingStarts: Bool = true) {
        self.rules = rules
        self.coverDesktop = coverDesktop
        self.hideWhenSharingStarts = hideWhenSharingStarts
    }

    enum CodingKeys: String, CodingKey { case rules, coverDesktop, hideWhenSharingStarts }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let decoded = try c.decodeIfPresent([CurtainRule].self, forKey: .rules) ?? CurtainSettings.defaults.rules
        // A hand-edited file may list an app twice; the first entry wins.
        var seen: Set<String> = []
        rules = decoded.filter { seen.insert($0.bundleID).inserted }
        coverDesktop = try c.decodeIfPresent(Bool.self, forKey: .coverDesktop) ?? true
        // Files from before 0.1.3 don't have it; they get the new default.
        hideWhenSharingStarts = try c.decodeIfPresent(Bool.self, forKey: .hideWhenSharingStarts) ?? true
    }

    static let browserPatterns = ["Private Browsing", "Incognito", "InPrivate", "Bank"]

    static let defaults = CurtainSettings(rules: [
        CurtainRule(bundleID: "com.apple.MobileSMS", name: "Messages", action: .hideApp),
        CurtainRule(bundleID: "net.whatsapp.WhatsApp", name: "WhatsApp", action: .hideApp),
        CurtainRule(bundleID: "com.facebook.archon.developerID", name: "Messenger", action: .hideApp),
        CurtainRule(bundleID: "ru.keepcoder.Telegram", name: "Telegram", action: .hideApp),
        CurtainRule(bundleID: "org.whispersystems.signal-desktop", name: "Signal", action: .hideApp),
        CurtainRule(bundleID: "com.apple.mail", name: "Mail", action: .hideApp),
        CurtainRule(bundleID: "com.apple.Passwords", name: "Passwords", action: .hideApp),
        CurtainRule(bundleID: "com.1password.1password", name: "1Password", action: .hideApp),
        CurtainRule(bundleID: "com.bitwarden.desktop", name: "Bitwarden", action: .hideApp),
        CurtainRule(bundleID: "com.apple.keychainaccess", name: "Keychain Access", action: .hideApp),
        CurtainRule(bundleID: "com.apple.Photos", name: "Photos", action: .hideApp),
        CurtainRule(
            bundleID: "com.apple.Safari", name: "Safari", action: .minimizeMatching, titlePatterns: browserPatterns),
        CurtainRule(
            bundleID: "com.google.Chrome", name: "Google Chrome", action: .minimizeMatching,
            titlePatterns: browserPatterns),
        CurtainRule(
            bundleID: "com.microsoft.edgemac", name: "Microsoft Edge", action: .minimizeMatching,
            titlePatterns: browserPatterns),
        CurtainRule(
            bundleID: "com.brave.Browser", name: "Brave Browser", action: .minimizeMatching,
            titlePatterns: browserPatterns),
        CurtainRule(
            bundleID: "company.thebrowser.Browser", name: "Arc", action: .minimizeMatching,
            titlePatterns: browserPatterns),
    ])
}

/// Reads and writes `~/Library/Application Support/Hideout/curtain.json`.
struct CurtainStore: Sendable {
    let url: URL

    init(url: URL = JournalStore.defaultURL.deletingLastPathComponent().appendingPathComponent("curtain.json")) {
        self.url = url
    }

    func load() -> CurtainSettings {
        guard let data = try? Data(contentsOf: url) else { return .defaults }
        do {
            return try JSONDecoder().decode(CurtainSettings.self, from: data)
        } catch {
            // Keep the unreadable file next to the new one instead of silently writing over it.
            let backup = url.appendingPathExtension("unreadable")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: url, to: backup)
            Logger(subsystem: "io.github.mf-deev.ghost", category: "Curtain")
                .error("curtain.json unreadable, kept as \(backup.lastPathComponent, privacy: .public)")
            return .defaults
        }
    }

    func save(_ settings: CurtainSettings) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(settings).write(to: url, options: .atomic)
        } catch {
            Logger(subsystem: "io.github.mf-deev.ghost", category: "Curtain")
                .error("Couldn't save the rules: \(error.localizedDescription, privacy: .public)")
        }
    }
}
