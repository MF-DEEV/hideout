// README recordings: a neutral stage under every window. Draws assets/stage.png over the
// wallpaper, the desktop icons and the widgets, and with --icons, a column of demo desktop icons,
// so recordings never show the real desktop. Runs until killed.
// Build: swiftc -O scripts/demos/stage.swift -o scripts/demos/out/stage
// Usage: stage <stage.png> [--icons]
import AppKit
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 2, let background = NSImage(contentsOfFile: args[1]) else {
    print("usage: stage <stage.png> [--icons]")
    exit(2)
}
let showIcons = args.contains("--icons")

final class StageView: NSView {
    let image: NSImage
    let icons: [(String, NSImage)]

    init(frame: NSRect, image: NSImage, icons: [(String, NSImage)]) {
        self.image = image
        self.icons = icons
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: bounds)
        let size: CGFloat = 64
        var y = bounds.maxY - 60 - size
        let x = bounds.maxX - 110
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.white,
            .paragraphStyle: style,
            .shadow: {
                let shadow = NSShadow()
                shadow.shadowBlurRadius = 2
                shadow.shadowColor = NSColor.black.withAlphaComponent(0.6)
                return shadow
            }(),
        ]
        for (name, icon) in icons {
            icon.draw(in: NSRect(x: x + 13, y: y, width: size, height: size))
            (name as NSString).draw(in: NSRect(x: x - 10, y: y - 34, width: 110, height: 32), withAttributes: attributes)
            y -= size + 52
        }
    }
}

let workspace = NSWorkspace.shared
let demoIcons: [(String, NSImage)] =
    showIcons
    ? [
        ("Contracts", workspace.icon(for: .folder)),
        ("Q4 salaries.xlsx", workspace.icon(for: UTType(filenameExtension: "xlsx") ?? .spreadsheet)),
        ("Passport scan.jpg", workspace.icon(for: .jpeg)),
        ("Bank statement.pdf", workspace.icon(for: .pdf)),
    ] : []

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
var windows: [NSWindow] = []
for screen in NSScreen.screens {
    let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
    // Over the real icons and the desktop widgets (desktopIconWindow + 2), under Hideout's cover (+3).
    window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 2)
    window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    window.ignoresMouseEvents = true
    window.isOpaque = true
    window.hasShadow = false
    window.contentView = StageView(frame: NSRect(origin: .zero, size: screen.frame.size), image: background, icons: demoIcons)
    window.setFrame(screen.frame, display: true)
    window.orderFrontRegardless()
    windows.append(window)
}
// Workspace icons arrive a moment later than the first draw; redraw until they're in.
Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
    windows.forEach { $0.contentView?.needsDisplay = true }
}
app.run()
