import CoreGraphics
import Foundation
import os

/// What Hideout changed and has to undo. Written to disk on every change, so a crash or a
/// force quit can be undone on the next launch. Holds IDs only, never window titles.
struct RestoreJournal: Codable, Equatable, Sendable {
    /// Hideout ran "Hideout Focus On" and hasn't turned it off yet.
    var focusTurnedOn = false
    /// Apps Hideout hid, by bundle ID and PID.
    var hiddenApps: [HiddenApp] = []
    /// Windows Hideout minimized through Accessibility.
    var minimizedWindows: [MinimizedWindow] = []

    struct HiddenApp: Codable, Equatable, Hashable, Sendable {
        var bundleID: String?
        var pid: Int32
    }

    struct MinimizedWindow: Codable, Equatable, Hashable, Sendable {
        var pid: Int32
        /// The window's number from the window server.
        var windowNumber: Int
        /// The app's bundle ID, so a reused PID after a reboot can't match.
        var bundleID: String?
        /// The window's frame when Hideout minimized it. After a crash, Hideout restores only a
        /// minimized window with exactly this frame, and only if no other one has it.
        var x: Double = 0
        var y: Double = 0
        var width: Double = 0
        var height: Double = 0

        var frame: CGRect { CGRect(x: x, y: y, width: width, height: height) }
    }

    var isEmpty: Bool { !focusTurnedOn && hiddenApps.isEmpty && minimizedWindows.isEmpty }
}

/// Reads and writes the journal at `~/Library/Application Support/Hideout/journal.json`.
final class JournalStore: Sendable {
    let url: URL
    private static let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Journal")

    init(url: URL = JournalStore.defaultURL) {
        self.url = url
    }

    static var defaultURL: URL {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return support.appendingPathComponent("Hideout", isDirectory: true).appendingPathComponent("journal.json")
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
