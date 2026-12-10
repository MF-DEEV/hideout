import Foundation

/// What a share looks like from outside: windows, processes or Accessibility titles.
/// Loaded from `signatures.json`, so a new app is a new entry, not new code.
struct SignatureFile: Decodable, Sendable {
    var version: Int
    var browsers: [String]
    var signatures: [Signature]

    static func load(from bundle: Bundle = .main) throws -> SignatureFile {
        guard let url = bundle.url(forResource: "signatures", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try decode(Data(contentsOf: url))
    }

    /// Decodes and expands `$browsers` in owner lists.
    static func decode(_ data: Data) throws -> SignatureFile {
        var file = try JSONDecoder().decode(SignatureFile.self, from: data)
        file.signatures = file.signatures.map { $0.expandingBrowsers(file.browsers) }
        return file
    }
}

enum ShareKind: String, Codable, Sendable, CaseIterable {
    /// A call or meeting app shares the screen.
    case call
    /// Something records the screen.
    case recording
}

enum SignatureRole: String, Codable, Sendable {
    /// The screen is being shared or recorded.
    case sharing
    /// A share picker is open. Nothing has left the Mac yet.
    case picker
}

enum OffScreenRule: String, Codable, Sendable {
    /// An off-screen match doesn't count.
    case ignore
    /// An off-screen match keeps an ongoing share alive while the system capture indicator is on
    /// (Chrome's "Hide" button leaves its bar in the list off screen).
    case holdWhileCaptureIndicator
}

struct Signature: Decodable, Sendable, Identifiable {
    var id: String
    var kind: ShareKind
    var role: SignatureRole
    var window: WindowRule?
    var process: ProcessRule?
    var accessibility: AccessibilityRule?
    var whenOffScreen: OffScreenRule = .ignore

    struct WindowRule: Decodable, Sendable {
        var owners: [String]
        var titleEquals: [String]?
        var titlePrefixes: [String]?
        var titleSuffixes: [String]?
        var layer: Int?

        func matches(_ window: WindowInfo) -> Bool {
            guard owners.contains(window.ownerName) else { return false }
            if let layer, window.layer != layer { return false }
            guard let title = window.name, !title.isEmpty else { return false }
            if let titleEquals, titleEquals.contains(title) { return true }
            if let titlePrefixes, titlePrefixes.contains(where: title.hasPrefix) { return true }
            if let titleSuffixes, titleSuffixes.contains(where: title.hasSuffix) { return true }
            return false
        }
    }

    struct ProcessRule: Decodable, Sendable {
        var names: [String]
        /// A single-letter flag that must appear in a short-option argument, e.g. `v` matches
        /// `-v` and `-pPviU` but not `--verbose`.
        var flag: String?

        func matches(_ process: RunningProcess) -> Bool {
            guard names.contains(process.name) else { return false }
            guard let flag else { return true }
            return process.arguments.dropFirst().contains { argument in
                argument.hasPrefix("-") && !argument.hasPrefix("--") && argument.dropFirst().contains(flag)
            }
        }
    }

    struct AccessibilityRule: Decodable, Sendable {
        var owners: [String]
        var titleContains: [String]

        func matches(_ window: AXWindowTitle) -> Bool {
            owners.contains(window.ownerName) && titleContains.contains(where: window.title.contains)
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, kind, role, window, process, accessibility, whenOffScreen
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        kind = try c.decode(ShareKind.self, forKey: .kind)
        role = try c.decode(SignatureRole.self, forKey: .role)
        window = try c.decodeIfPresent(WindowRule.self, forKey: .window)
        process = try c.decodeIfPresent(ProcessRule.self, forKey: .process)
        accessibility = try c.decodeIfPresent(AccessibilityRule.self, forKey: .accessibility)
        whenOffScreen = try c.decodeIfPresent(OffScreenRule.self, forKey: .whenOffScreen) ?? .ignore
    }

    func expandingBrowsers(_ browsers: [String]) -> Signature {
        func expand(_ owners: [String]) -> [String] {
            owners.flatMap { $0 == "$browsers" ? browsers : [$0] }
        }
        var copy = self
        copy.window?.owners = expand(window?.owners ?? [])
        copy.accessibility?.owners = expand(accessibility?.owners ?? [])
        return copy
    }
}
