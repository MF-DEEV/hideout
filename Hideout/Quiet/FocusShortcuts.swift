import AppKit
import Foundation
import os

/// The two Shortcuts that switch Do Not Disturb on and off. Focus has no public API,
/// so Hideout runs these through the `shortcuts` command line tool.
enum FocusShortcuts {
    static let onName = "Hideout Focus On"
    static let offName = "Hideout Focus Off"
    static let names = [onName, offName]

    private static let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "FocusShortcuts")

    /// The Hideout shortcuts that don't appear in `shortcuts list` output.
    static func missing(in listOutput: String) -> [String] {
        let installed = Set(
            listOutput.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) })
        return names.filter { !installed.contains($0) }
    }

    /// The Hideout shortcuts that aren't installed, or `nil` when `shortcuts list` failed.
    static func missingNames() async -> [String]? {
        await Task.detached(priority: .utility) {
            run("/usr/bin/shortcuts", ["list"]).map(missing(in:))
        }.value
    }

    /// The signed shortcut files `scripts/build.sh` puts into the app bundle.
    static func bundledFiles(in bundle: Bundle = .main) -> [URL] {
        names.compactMap { bundle.url(forResource: $0, withExtension: "shortcut", subdirectory: "Shortcuts") }
    }

    /// Opens each bundled shortcut file. Shortcuts shows its import sheet, one click per shortcut.
    @MainActor
    static func install(only wanted: [String] = names) {
        let files = bundledFiles().filter { wanted.contains($0.deletingPathExtension().lastPathComponent) }
        if files.isEmpty {
            logger.error("No bundled shortcut files found")
        }
        for file in files {
            NSWorkspace.shared.open(file)
        }
    }

    private static func run(_ path: String, _ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            logger.error("Couldn't run shortcuts: \(error.localizedDescription, privacy: .public)")
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}
