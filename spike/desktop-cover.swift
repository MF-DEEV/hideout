// M0 spike, experiment 5: cover the desktop icons with a window that shows the wallpaper.
// Build: swiftc spike/desktop-cover.swift -o spike/bin/desktop-cover
// Usage: desktop-cover <out-dir> [seconds=20] [--pass-through]
// While the cover is up it captures, with ScreenCaptureKit, only the wallpaper, the Finder
// desktop icons and the cover, once without and once with the cover, and writes
// <out-dir>/desktop-without-cover.png and <out-dir>/desktop-with-cover.png.

import AppKit
import ScreenCaptureKit

let args = CommandLine.arguments
guard args.count >= 2 else {
    print("usage: desktop-cover <out-dir> [seconds] [--pass-through]")
    exit(2)
}
let outDir = URL(fileURLWithPath: args[1])
let seconds = args.count > 2 ? Double(args[2]) ?? 20 : 20
let passThrough = args.contains("--pass-through")

final class CoverWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// NSWorkspace.desktopImageURL can return a stale or default image (it did on this Mac), so the
// cover shows a ScreenCaptureKit capture of the Dock's wallpaper window instead, if one is given.
@MainActor
func makeCovers(wallpaper: CGImage?) -> [NSWindow] {
    NSScreen.screens.map { screen in
        let w = CoverWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        w.isOpaque = true
        w.hasShadow = false
        w.ignoresMouseEvents = passThrough
        w.title = "Ghost desktop cover"
        let view = NSImageView(frame: NSRect(origin: .zero, size: screen.frame.size))
        view.imageScaling = .scaleAxesIndependently
        if let wallpaper {
            view.image = NSImage(cgImage: wallpaper, size: screen.frame.size)
        } else if let url = NSWorkspace.shared.desktopImageURL(for: screen), let img = NSImage(contentsOf: url) {
            view.image = img
        } else {
            w.backgroundColor = .black
        }
        w.contentView = view
        w.setFrame(screen.frame, display: true)
        w.orderFrontRegardless()
        return w
    }
}

func save(_ image: CGImage, _ name: String) throws {
    let rep = NSBitmapImageRep(cgImage: image)
    try rep.representation(using: .png, properties: [:])!.write(to: outDir.appendingPathComponent(name))
}

func captureDesktopLayers(including coverIDs: [CGWindowID], icons: Bool = true) async throws -> CGImage {
    let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    guard let display = content.displays.first else { throw NSError(domain: "cover", code: 1) }
    let desktopLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
    let windows = content.windows.filter { w in
        let owner = w.owningApplication?.bundleIdentifier ?? ""
        let isWallpaper = owner == "com.apple.dock" && (w.title ?? "").hasPrefix("Wallpaper")
        let isIcons = owner == "com.apple.finder" && w.windowLayer == desktopLevel
        return isWallpaper || (icons && isIcons) || coverIDs.contains(w.windowID)
    }
    print("capturing \(windows.count) windows: \(windows.map { "\($0.owningApplication?.applicationName ?? "?") L\($0.windowLayer)" })")
    let filter = SCContentFilter(display: display, including: windows)
    let config = SCStreamConfiguration()
    config.width = display.width
    config.height = display.height
    return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
}

try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

Task { @MainActor in
    do {
        let before = try await captureDesktopLayers(including: [])
        try save(before, "desktop-without-cover.png")
        let wallpaper = try await captureDesktopLayers(including: [], icons: false)
        let covers = makeCovers(wallpaper: wallpaper)
        try await Task.sleep(for: .seconds(1.5))
        let ids = covers.map { CGWindowID($0.windowNumber) }
        print("cover windows \(ids) at level \(covers[0].level.rawValue), desktop icons at \(CGWindowLevelForKey(.desktopIconWindow)), passThrough=\(passThrough)")
        let after = try await captureDesktopLayers(including: ids)
        try save(after, "desktop-with-cover.png")
        print("saved captures to \(outDir.path); cover stays up for \(seconds)s")
        try await Task.sleep(for: .seconds(seconds))
        covers.forEach { $0.close() }
    } catch {
        print("error: \(error)")
    }
    exit(0)
}
app.run()
