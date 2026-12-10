// M0 spike, experiment 4: hide and restore apps and windows, touching only what we changed.
// Build: swiftc spike/hide-restore.swift -o spike/bin/hide-restore
// Usage:
//   hide-restore app <bundle id>              hide the app if it is visible, wait, restore it
//   hide-restore windows <bundle id>          list AX windows with minimized / fullscreen state
//   hide-restore minimize <bundle id> <title> minimize the matching window if it is not minimized, wait, restore it
//   hide-restore fullscreen <bundle id> <title> on|off

import AppKit
import ApplicationServices
import Foundation

func log(_ s: String) {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss.SSS"
    print("\(f.string(from: Date())) \(s)")
    fflush(stdout)
}

func app(_ bundleID: String) -> NSRunningApplication? {
    NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
}

func axWindows(_ pid: pid_t) -> [AXUIElement] {
    var v: AnyObject?
    AXUIElementCopyAttributeValue(AXUIElementCreateApplication(pid), kAXWindowsAttribute as CFString, &v)
    return (v as? [AXUIElement]) ?? []
}
func bool(_ el: AXUIElement, _ a: String) -> Bool? {
    var v: AnyObject?
    guard AXUIElementCopyAttributeValue(el, a as CFString, &v) == .success else { return nil }
    return (v as? NSNumber)?.boolValue
}
func title(_ el: AXUIElement) -> String {
    var v: AnyObject?
    AXUIElementCopyAttributeValue(el, kAXTitleAttribute as CFString, &v)
    return (v as? String) ?? ""
}
func set(_ el: AXUIElement, _ a: String, _ value: Bool) -> AXError {
    AXUIElementSetAttributeValue(el, a as CFString, value as CFBoolean)
}
func onScreenWindowCount(_ pid: pid_t) -> Int {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return list.filter { ($0[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid && ($0[kCGWindowLayer as String] as? NSNumber)?.intValue == 0 }.count
}
func spin(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }

let a = CommandLine.arguments
guard a.count >= 3, let target = app(a[2]) else {
    print("app not running or bad usage")
    exit(2)
}
let pid = target.processIdentifier
print("AX trusted: \(AXIsProcessTrusted()), pid \(pid)")

switch a[1] {
case "app":
    let wasHidden = target.isHidden
    log("before: isHidden=\(wasHidden) onScreenWindows=\(onScreenWindowCount(pid))")
    if wasHidden {
        log("already hidden: leave it alone, nothing to restore")
        exit(0)
    }
    let ok = target.hide()
    spin(1.5)
    log("hide() returned \(ok); isHidden=\(target.isHidden) onScreenWindows=\(onScreenWindowCount(pid))")
    spin(2)
    let ok2 = target.unhide()
    spin(1.5)
    log("unhide() returned \(ok2); isHidden=\(target.isHidden) onScreenWindows=\(onScreenWindowCount(pid))")
case "windows":
    for w in axWindows(pid) {
        log("\"\(title(w))\" minimized=\(bool(w, kAXMinimizedAttribute).map(String.init) ?? "?") fullscreen=\(bool(w, "AXFullScreen").map(String.init) ?? "?")")
    }
case "minimize":
    guard a.count >= 4, let w = axWindows(pid).first(where: { title($0).contains(a[3]) }) else {
        print("window not found")
        exit(1)
    }
    let wasMin = bool(w, kAXMinimizedAttribute) ?? false
    let fs = bool(w, "AXFullScreen") ?? false
    log("before: minimized=\(wasMin) fullscreen=\(fs)")
    if wasMin {
        log("already minimized: leave it alone")
        exit(0)
    }
    let r = set(w, kAXMinimizedAttribute, true)
    spin(1.5)
    log("set minimized -> \(r.rawValue); now minimized=\(bool(w, kAXMinimizedAttribute).map(String.init) ?? "?")")
    spin(2)
    let r2 = set(w, kAXMinimizedAttribute, false)
    spin(1.5)
    log("restore -> \(r2.rawValue); now minimized=\(bool(w, kAXMinimizedAttribute).map(String.init) ?? "?") fullscreen=\(bool(w, "AXFullScreen").map(String.init) ?? "?")")
case "fullscreen":
    guard a.count >= 5, let w = axWindows(pid).first(where: { title($0).contains(a[3]) }) else {
        print("window not found")
        exit(1)
    }
    let r = set(w, "AXFullScreen", a[4] == "on")
    spin(2.5)
    log("set fullscreen \(a[4]) -> \(r.rawValue); now \(bool(w, "AXFullScreen").map(String.init) ?? "?")")
default:
    exit(2)
}
