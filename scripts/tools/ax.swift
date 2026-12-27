// Inspect and press Accessibility elements of another app.
// Build: swiftc scripts/tools/ax.swift -o scripts/tools/bin/ax
// Usage:
//   ax tree <pid> [windowTitleSubstring] [maxDepth=8]
//   ax press <pid> <windowTitleSubstring> <buttonTitleOrDescription>

import ApplicationServices
import Foundation

func attr(_ el: AXUIElement, _ name: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(el, name as CFString, &v) == .success ? v : nil
}
func str(_ el: AXUIElement, _ name: String) -> String { (attr(el, name) as? String) ?? "" }
func children(_ el: AXUIElement) -> [AXUIElement] { (attr(el, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func label(_ el: AXUIElement) -> String {
    [str(el, kAXTitleAttribute), str(el, kAXDescriptionAttribute), str(el, kAXValueAttribute)]
        .filter { !$0.isEmpty }.joined(separator: " | ")
}

func dump(_ el: AXUIElement, depth: Int, max: Int) {
    guard depth <= max else { return }
    let role = str(el, kAXRoleAttribute)
    print(String(repeating: "  ", count: depth) + "\(role) \(label(el))")
    for c in children(el) { dump(c, depth: depth + 1, max: max) }
}

func find(_ el: AXUIElement, depth: Int = 0, where pred: (AXUIElement) -> Bool) -> AXUIElement? {
    if pred(el) { return el }
    guard depth < 25 else { return nil }
    for c in children(el) { if let f = find(c, depth: depth + 1, where: pred) { return f } }
    return nil
}

func windows(of pid: pid_t, matching sub: String?) -> [AXUIElement] {
    let app = AXUIElementCreateApplication(pid)
    let ws = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    guard let sub, !sub.isEmpty else { return ws }
    return ws.filter { str($0, kAXTitleAttribute).contains(sub) }
}

let a = CommandLine.arguments
guard a.count >= 3, let pid = pid_t(a[2]) else {
    print("usage: ax tree <pid> [title] [depth] | ax press <pid> <title> <button>")
    exit(2)
}
switch a[1] {
case "tree":
    let ws = windows(of: pid, matching: a.count > 3 ? a[3] : nil)
    let max = a.count > 4 ? Int(a[4]) ?? 8 : 8
    if ws.isEmpty { print("no windows") }
    for w in ws { dump(w, depth: 0, max: max) }
case "press":
    guard a.count >= 5 else { exit(2) }
    for w in windows(of: pid, matching: a[3]) {
        if let b = find(w, where: { [kAXButtonRole, "AXLink", "AXMenuItem", "AXUnknown", kAXRadioButtonRole, kAXCheckBoxRole].contains(str($0, kAXRoleAttribute)) && label($0).contains(a[4]) }) {
            let r = AXUIElementPerformAction(b, kAXPressAction as CFString)
            print("pressed \(label(b)): \(r.rawValue)")
            exit(r == .success ? 0 : 1)
        }
    }
    print("button not found")
    exit(1)
case "center":
    // Prints the screen center of the first element whose label contains the text, for scripts/tools/bin/click.
    guard a.count >= 5 else { exit(2) }
    for w in windows(of: pid, matching: a[3]) {
        if let el = find(w, where: { label($0).contains(a[4]) }) {
            var p = CGPoint.zero
            var s = CGSize.zero
            if let pv = attr(el, kAXPositionAttribute) { AXValueGetValue(pv as! AXValue, .cgPoint, &p) }
            if let sv = attr(el, kAXSizeAttribute) { AXValueGetValue(sv as! AXValue, .cgSize, &s) }
            print("\(Int(p.x + s.width / 2)) \(Int(p.y + s.height / 2))")
            exit(0)
        }
    }
    print("not found")
    exit(1)
default:
    exit(2)
}
