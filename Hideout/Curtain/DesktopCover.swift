import AppKit
import ScreenCaptureKit
import os

/// Covers the desktop icons with a picture of the wallpaper, one window per screen, just above
/// the icon layer and below every app window. Viewers must see it, so unlike Hideout's other
/// windows it keeps the default `sharingType`.
@MainActor
final class DesktopCover {
    private var windows: [NSWindow] = []
    /// Bumped by `hide()`, so a capture that finishes after it doesn't put the cover up.
    private var generation = 0
    private let logger = Logger(subsystem: "io.github.mf-deev.ghost", category: "Curtain")

    var isShown: Bool { !windows.isEmpty }

    func show() async {
        guard windows.isEmpty else { return }
        let myGeneration = generation
        let wallpapers = await Self.captureWallpapers()
        guard windows.isEmpty, generation == myGeneration else { return }
        for screen in NSScreen.screens {
            let window = CoverWindow(
                contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
            window.isOpaque = true
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.title = "Hideout desktop cover"
            let view = NSImageView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.imageScaling = .scaleAxesIndependently
            if let image = wallpapers[screen.displayID] {
                view.image = NSImage(cgImage: image, size: screen.frame.size)
            } else {
                // No Screen Recording: a plain dark cover still hides the icons.
                window.backgroundColor = .windowBackgroundColor
            }
            window.contentView = view
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            windows.append(window)
        }
        logger.info("Desktop cover up on \(self.windows.count) screens")
    }

    func hide() {
        generation += 1
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }

    /// Captures the Dock's `Wallpaper-*` window per display. `NSWorkspace.desktopImageURL`
    /// returned a default picture on this Mac in M0, so it's not used.
    private static func captureWallpapers() async -> [CGDirectDisplayID: CGImage] {
        guard CGPreflightScreenCaptureAccess() else { return [:] }
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            var result: [CGDirectDisplayID: CGImage] = [:]
            for display in content.displays {
                let wallpaper = content.windows.filter {
                    $0.owningApplication?.bundleIdentifier == "com.apple.dock"
                        && ($0.title ?? "").hasPrefix("Wallpaper")
                        && display.frame.intersects($0.frame)
                }
                guard !wallpaper.isEmpty else { continue }
                let filter = SCContentFilter(display: display, including: wallpaper)
                let config = SCStreamConfiguration()
                config.width = display.width * 2
                config.height = display.height * 2
                config.showsCursor = false
                result[display.displayID] = try await SCScreenshotManager.captureImage(
                    contentFilter: filter, configuration: config)
            }
            return result
        } catch {
            return [:]
        }
    }
}

private final class CoverWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
