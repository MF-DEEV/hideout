import Foundation
import os

/// What Ghost changed and has to undo. Written to disk on every change, so a crash or a
/// force quit can be undone on the next launch. Holds IDs only, never window titles.
struct RestoreJournal: Codable, Equatable, Sendable {
    /// Ghost ran "Ghost Focus On" and hasn't turned it off yet.
    var focusTurnedOn = false
    /// Apps Ghost hid, by bundle ID and PID.
    var hiddenApps: [HiddenApp] = []
    /// Windows Ghost minimized through Accessibility.
    var minimizedWindows: [MinimizedWindow] = []

    struct HiddenApp: Codable, Equatable, Hashable, Sendable {
        var bundleID: String?
        var pid: Int32
    }

    struct MinimizedWindow: Codable, Equatable, Hashable, Sendable {
        var pid: Int32
        /// The window's number from the window server.
        var windowNumber: Int
    }

    var isEmpty: Bool { !focusTurnedOn && hiddenApps.isEmpty && minimizedWindows.isEmpty }
}

/// Reads and writes the journal at `~/Library/Application Support/Ghost/journal.json`.
final class JournalStore: Sendable {
    let url: URL
    private static let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Journal")

    init(url: URL = JournalStore.defaultURL) {
        self.url = url
    }

    static var defaultURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Ghost", isDirectory: true).appendingPathComponent("journal.json")
    }

    func load() -> RestoreJournal {
        guard let data = try? Data(contentsOf: url) else { return RestoreJournal() }
        do {
            return try JSONDecoder().decode(RestoreJournal.self, from: data)
        } catch {
            Self.logger.error("Journal unreadable, starting empty: \(error.localizedDescription, privacy: .public)")
            return RestoreJournal()
        }
    }

    func save(_ journal: RestoreJournal) {
        do {
            if journal.isEmpty {
                try? FileManager.default.removeItem(at: url)
                return
            }
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(journal)
            try data.write(to: url, options: [.atomic])
        } catch {
            Self.logger.error("Couldn't write the journal: \(error.localizedDescription, privacy: .public)")
        }
    }
}
