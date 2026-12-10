// M0 spike, experiment 2: a red window with sharingType = .none next to a green normal window.
// Build: swiftc spike/sharingtype-test.swift -o spike/bin/sharingtype-test
// Usage: sharingtype-test [seconds=60]
// Share the whole screen in a call app and look at what the viewer sees: green should be
// there, red should not.
import AppKit

let seconds = CommandLine.arguments.count > 1 ? Double(CommandLine.arguments[1]) ?? 60 : 60
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

func makeWindow(_ title: String, _ color: NSColor, x: CGFloat, hidden: Bool) -> NSWindow {
    let w = NSWindow(contentRect: NSRect(x: x, y: 300, width: 360, height: 240), styleMask: [.titled], backing: .buffered, defer: false)
    w.title = title
    w.backgroundColor = color
    w.level = .floating
    if hidden { w.sharingType = .none }
    let label = NSTextField(labelWithString: hidden ? "RED: sharingType = .none" : "GREEN: normal window")
    label.font = .boldSystemFont(ofSize: 22)
    label.textColor = .white
    label.frame = NSRect(x: 20, y: 100, width: 330, height: 30)
    w.contentView?.addSubview(label)
    w.orderFrontRegardless()
    print("\(title): window \(w.windowNumber) sharingType \(w.sharingType.rawValue)")
    return w
}
let red = makeWindow("Ghost test RED", .systemRed, x: 200, hidden: true)
let green = makeWindow("Ghost test GREEN", .systemGreen, x: 600, hidden: false)
fflush(stdout)
DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { exit(0) }
withExtendedLifetime([red, green]) { app.run() }
