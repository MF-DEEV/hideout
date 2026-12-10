import Foundation

@testable import Hideout

/// One line of a recorded window list fixture (see `HideoutTests/Fixtures/windowlists/`).
struct FixtureFrame: Decodable {
    var t: Double
    var screenRecording: Bool?
    var windows: [WindowInfo]
    var processes: [RunningProcess]
}

enum Fixtures {
    static func frames(_ name: String) throws -> [FixtureFrame] {
        let bundle = Bundle(for: BundleToken.self)
        guard let url = bundle.url(forResource: name, withExtension: "jsonl", subdirectory: "Fixtures/windowlists")
        else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: name])
        }
        let decoder = JSONDecoder()
        return try String(contentsOf: url, encoding: .utf8)
            .split(whereSeparator: \.isNewline)
            .map { try decoder.decode(FixtureFrame.self, from: Data($0.utf8)) }
    }

    static let windowListNames = [
        "chrome-test-hide", "chrome-test-picker", "chrome-test-screen", "chrome-test-syspicker", "chrome-test-tab",
        "chrome-test-window", "idle-av", "quicktime-screen", "quicktime-stop", "sc-linger", "screencapture-v",
        "zoom-session",
    ]
}

private final class BundleToken {}
