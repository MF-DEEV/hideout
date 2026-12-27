import CoreGraphics
import Foundation

/// One entry of the window server's window list, in the shape the test fixtures use.
struct WindowInfo: Codable, Equatable, Sendable {
    var number: Int
    var ownerName: String
    var ownerPID: Int32
    var bundleID: String?
    var name: String?
    var layer: Int
    var alpha: Double
    var onScreen: Bool
    var sharingState: Int
    var x: Double
    var y: Double
    var width: Double
    var height: Double
}

enum WindowList {
    /// Every window the window server reports, on screen or not.
    /// Titles (`name`) are only filled in for other apps when Hideout has Screen Recording.
    static func snapshot() -> [WindowInfo] {
        let options: CGWindowListOption = [.optionAll, .excludeDesktopElements]
        guard let raw = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        return raw.map(WindowInfo.init(cgEntry:))
    }
}

extension WindowInfo {
    init(cgEntry entry: [String: Any]) {
        func number(_ key: CFString) -> NSNumber? { entry[key as String] as? NSNumber }
        let bounds = entry[kCGWindowBounds as String] as? [String: Any] ?? [:]
        func bound(_ key: String) -> Double { (bounds[key] as? NSNumber)?.doubleValue ?? 0 }
        self.init(
            number: number(kCGWindowNumber)?.intValue ?? 0,
            ownerName: entry[kCGWindowOwnerName as String] as? String ?? "",
            ownerPID: number(kCGWindowOwnerPID)?.int32Value ?? -1,
            bundleID: nil,
            name: entry[kCGWindowName as String] as? String,
            layer: number(kCGWindowLayer)?.intValue ?? 0,
            alpha: number(kCGWindowAlpha)?.doubleValue ?? 1,
            onScreen: number(kCGWindowIsOnscreen)?.boolValue ?? false,
            sharingState: number(kCGWindowSharingState)?.intValue ?? -1,
            x: bound("X"),
            y: bound("Y"),
            width: bound("Width"),
            height: bound("Height")
        )
    }
}
