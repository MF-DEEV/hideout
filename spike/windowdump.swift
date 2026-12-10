// M0 spike, experiment 1: dump the window list and the process list once per interval.
//
// Build: swiftc -O spike/windowdump.swift -o spike/bin/windowdump
// Usage: spike/bin/windowdump <out.jsonl> [seconds=10] [--interval 1.0] [--diff] [--quiet]
//   seconds = 0 runs until Ctrl-C.
//   --diff prints windows and processes that appear or disappear between ticks to stderr.
//
// Each line of the output is one snapshot:
//   {"t": <unix time>, "screenRecording": bool, "windows": [...], "processes": [...]}

import AppKit
import CoreGraphics
import Darwin
import Foundation

struct WindowInfo: Codable, Hashable {
    var number: Int
    var ownerName: String
    var ownerPID: Int32
    var bundleID: String?
    var name: String?
    var layer: Int
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var alpha: Double
    var onScreen: Bool
    var sharingState: Int
}

struct ProcessInfoEntry: Codable, Hashable {
    var pid: Int32
    var name: String
    var path: String?
    var bundleID: String?
}

struct Snapshot: Codable {
    var t: Double
    var screenRecording: Bool
    var windows: [WindowInfo]
    var processes: [ProcessInfoEntry]
}

func bundleID(for pid: Int32) -> String? {
    NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
}

func windows() -> [WindowInfo] {
    guard let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] else {
        return []
    }
    var cache: [Int32: String?] = [:]
    return list.map { w in
        let pid = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? -1
        if cache[pid] == nil { cache[pid] = .some(bundleID(for: pid)) }
        let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
        func d(_ k: String) -> Double { (b[k] as? NSNumber)?.doubleValue ?? 0 }
        return WindowInfo(
            number: (w[kCGWindowNumber as String] as? NSNumber)?.intValue ?? 0,
            ownerName: w[kCGWindowOwnerName as String] as? String ?? "",
            ownerPID: pid,
            bundleID: cache[pid] ?? nil,
            name: w[kCGWindowName as String] as? String,
            layer: (w[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0,
            x: d("X"), y: d("Y"), width: d("Width"), height: d("Height"),
            alpha: (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1,
            onScreen: (w[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false,
            sharingState: (w[kCGWindowSharingState as String] as? NSNumber)?.intValue ?? -1
        )
    }
}

func processes() -> [ProcessInfoEntry] {
    let count = proc_listallpids(nil, 0)
    guard count > 0 else { return [] }
    var pids = [Int32](repeating: 0, count: Int(count) * 2)
    let n = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, Int32($0.count)) }
    guard n > 0 else { return [] }
    var result: [ProcessInfoEntry] = []
    for pid in pids.prefix(Int(n)) where pid > 0 {
        var nameBuf = [CChar](repeating: 0, count: 256)
        proc_name(pid, &nameBuf, UInt32(nameBuf.count))
        var pathBuf = [CChar](repeating: 0, count: 4096)
        let len = proc_pidpath(pid, &pathBuf, UInt32(pathBuf.count))
        let path = len > 0 ? String(cString: pathBuf) : nil
        var name = String(cString: nameBuf)
        if name.isEmpty, let path { name = (path as NSString).lastPathComponent }
        result.append(ProcessInfoEntry(pid: pid, name: name, path: path, bundleID: bundleID(for: pid)))
    }
    return result.sorted { $0.pid < $1.pid }
}

// MARK: - CLI

var args = Array(CommandLine.arguments.dropFirst())
func flag(_ f: String) -> Bool {
    if let i = args.firstIndex(of: f) { args.remove(at: i); return true }
    return false
}
func option(_ f: String) -> String? {
    guard let i = args.firstIndex(of: f), i + 1 < args.count else { return nil }
    let v = args[i + 1]
    args.removeSubrange(i...(i + 1))
    return v
}

let showDiff = flag("--diff")
let quiet = flag("--quiet")
let interval = Double(option("--interval") ?? "1") ?? 1
guard let outPath = args.first else {
    FileHandle.standardError.write("usage: windowdump <out.jsonl> [seconds=10] [--interval 1] [--diff] [--quiet]\n".data(using: .utf8)!)
    exit(2)
}
let seconds = args.count > 1 ? Double(args[1]) ?? 10 : 10

let hasAccess = CGPreflightScreenCaptureAccess()
if !hasAccess {
    FileHandle.standardError.write(
        "WARNING: no Screen Recording permission. Window titles will be empty and sharingState 0.\n".data(using: .utf8)!)
}

FileManager.default.createFile(atPath: outPath, contents: nil)
guard let out = FileHandle(forWritingAtPath: outPath) else {
    FileHandle.standardError.write("cannot open \(outPath)\n".data(using: .utf8)!)
    exit(1)
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]

func windowKey(_ w: WindowInfo) -> String {
    "\(w.ownerName)[\(w.ownerPID)] #\(w.number) L\(w.layer) \"\(w.name ?? "")\" \(Int(w.width))x\(Int(w.height)) on=\(w.onScreen) share=\(w.sharingState)"
}
func processKey(_ p: ProcessInfoEntry) -> String { "\(p.name)[\(p.pid)] \(p.bundleID ?? p.path ?? "")" }

var prevWindows: Set<String> = []
var prevProcs: Set<String> = []
let start = Date()
var tick = 0
while seconds == 0 || Date().timeIntervalSince(start) < seconds {
    let tickStart = Date()
    let snap = Snapshot(
        t: tickStart.timeIntervalSince1970, screenRecording: hasAccess, windows: windows(), processes: processes())
    var line = try encoder.encode(snap)
    line.append(0x0A)
    out.write(line)

    if showDiff {
        let ws = Set(snap.windows.map(windowKey))
        let ps = Set(snap.processes.map(processKey))
        if tick > 0 {
            let stamp = String(format: "%6.1fs", tickStart.timeIntervalSince(start))
            for k in ws.subtracting(prevWindows).sorted() { print("\(stamp) +W \(k)") }
            for k in prevWindows.subtracting(ws).sorted() { print("\(stamp) -W \(k)") }
            for k in ps.subtracting(prevProcs).sorted() { print("\(stamp) +P \(k)") }
            for k in prevProcs.subtracting(ps).sorted() { print("\(stamp) -P \(k)") }
            fflush(stdout)
        }
        prevWindows = ws
        prevProcs = ps
    } else if !quiet {
        print(String(format: "tick %d: %d windows, %d processes", tick, snap.windows.count, snap.processes.count))
        fflush(stdout)
    }
    tick += 1
    let elapsed = Date().timeIntervalSince(tickStart)
    if elapsed < interval { Thread.sleep(forTimeInterval: interval - elapsed) }
}
try out.close()
