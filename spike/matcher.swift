// M0 spike, experiment 7: poll the window list and match share signatures found in experiment 1.
// Build: swiftc -O spike/matcher.swift -o spike/bin/matcher
// Usage: spike/bin/matcher [seconds=600] [--interval 1.0]
// Prints one line whenever the set of active sources changes, with a timestamp,
// and at the end the average time spent per poll.

import AppKit
import CoreGraphics
import Foundation

struct Source: Hashable, CustomStringConvertible {
    var kind: String
    var detail: String
    var description: String { "\(kind)(\(detail))" }
}

let browserOwners: Set<String> = ["Google Chrome", "Microsoft Edge", "Brave Browser", "Arc", "Chromium", "Vivaldi", "Opera"]

func poll() -> Set<Source> {
    var found: Set<Source> = []
    guard let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] else { return found }
    for w in list {
        let owner = w[kCGWindowOwnerName as String] as? String ?? ""
        let name = w[kCGWindowName as String] as? String ?? ""
        let layer = (w[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0
        let onScreen = (w[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false
        if browserOwners.contains(owner), layer == 25 {
            if name.hasSuffix(" is sharing your screen.") || name.hasSuffix(" is sharing a window.") {
                found.insert(Source(kind: "browserBar", detail: "\(owner) \(onScreen ? "visible" : "hidden")"))
            }
        }
        if browserOwners.contains(owner), name.hasPrefix("Choose what to share with ") , onScreen {
            found.insert(Source(kind: "browserPicker", detail: owner))
        }
        if owner == "Control Centre" {
            if name.hasPrefix("SharedContentPicker") { found.insert(Source(kind: "systemPicker", detail: "")) }
            if name == "AudioVideoModule", onScreen { found.insert(Source(kind: "avIndicator", detail: "")) }
        }
    }
    return found
}

var args = Array(CommandLine.arguments.dropFirst())
var interval = 1.0
if let i = args.firstIndex(of: "--interval"), i + 1 < args.count {
    interval = Double(args[i + 1]) ?? 1
    args.removeSubrange(i...(i + 1))
}
let seconds = args.first.flatMap(Double.init) ?? 600

let fmt = DateFormatter()
fmt.dateFormat = "HH:mm:ss.SSS"
var previous: Set<Source> = []
var pollTime = 0.0
var polls = 0
let start = Date()
print("\(fmt.string(from: Date())) start, interval \(interval)s, screenRecording=\(CGPreflightScreenCaptureAccess())")
fflush(stdout)
while Date().timeIntervalSince(start) < seconds {
    let t0 = Date()
    let now = poll()
    pollTime += Date().timeIntervalSince(t0)
    polls += 1
    if now != previous {
        print("\(fmt.string(from: Date())) sources: \(now.map(\.description).sorted())")
        fflush(stdout)
        previous = now
    }
    Thread.sleep(forTimeInterval: max(0, interval - Date().timeIntervalSince(t0)))
}
print(String(format: "polls %d, avg poll %.2f ms", polls, pollTime / Double(max(polls, 1)) * 1000))
