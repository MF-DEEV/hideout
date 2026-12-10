// README recordings: hides every regular app except the ones named, and checks that each one
// really hid (hide() returns false even when it works, and some apps need a second try).
// Prints the PIDs it hid, one per line, for --unhide.
// Usage: hideapps [keep-bundle-id ...]     unhide: hideapps --unhide <pid ...>
import AppKit

let args = Array(CommandLine.arguments.dropFirst())
if args.first == "--offenders" {
    // PIDs that own a normal on-screen window and aren't in the allowed list.
    let allowed = Set(args.dropFirst().compactMap(Int32.init))
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    var seen: Set<Int32> = []
    for window in list {
        let layer = (window[kCGWindowLayer as String] as? NSNumber)?.intValue ?? -1
        let pid = (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
        let bounds = window[kCGWindowBounds as String] as? [String: Any] ?? [:]
        let width = (bounds["Width"] as? NSNumber)?.doubleValue ?? 0
        guard (0..<20).contains(layer), width > 40, !allowed.contains(pid), seen.insert(pid).inserted else { continue }
        print(pid)
    }
    exit(0)
}
if args.first == "--hide" {
    for pid in args.dropFirst().compactMap(Int32.init) { _ = NSRunningApplication(processIdentifier: pid)?.hide() }
    RunLoop.current.run(until: Date().addingTimeInterval(0.8))
    exit(0)
}
if args.first == "--unhide" {
    for pid in args.dropFirst().compactMap(Int32.init) {
        _ = NSRunningApplication(processIdentifier: pid)?.unhide()
    }
    exit(0)
}
let keep = Set(args)
let targets = NSWorkspace.shared.runningApplications.filter {
    $0.activationPolicy == .regular && !$0.isHidden && !keep.contains($0.bundleIdentifier ?? "")
}
for attempt in 0..<4 {
    let left = targets.filter { !$0.isHidden }
    if left.isEmpty { break }
    if attempt > 0 {
        // A frontmost app sometimes refuses; bring Finder forward and try again.
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.activate()
    }
    left.forEach { _ = $0.hide() }
    RunLoop.current.run(until: Date().addingTimeInterval(0.8))
}
for app in targets {
    print(app.processIdentifier)
    if !app.isHidden {
        FileHandle.standardError.write("still visible: \(app.localizedName ?? "?")\n".data(using: .utf8)!)
    }
}
