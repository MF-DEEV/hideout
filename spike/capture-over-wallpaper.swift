// M0 spike helper: capture the given windows composited over the wallpaper only (no other apps),
// so Liquid Glass has a real backdrop without showing anything private.
// Build: swiftc spike/capture-over-wallpaper.swift -o spike/bin/capture-over-wallpaper
// Usage: capture-over-wallpaper <out.png> <windowID>... [--crop x,y,w,h]
import AppKit
import ScreenCaptureKit

var args = Array(CommandLine.arguments.dropFirst())
var crop: CGRect?
if let i = args.firstIndex(of: "--crop") {
    let p = args[i + 1].split(separator: ",").compactMap { Double($0) }
    crop = CGRect(x: p[0], y: p[1], width: p[2], height: p[3])
    args.removeSubrange(i...(i + 1))
}
let out = URL(fileURLWithPath: args[0])
let ids = Set(args.dropFirst().compactMap { UInt32($0) })
let sem = DispatchSemaphore(value: 0)
Task {
    do {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        let display = content.displays[0]
        let windows = content.windows.filter {
            ids.contains($0.windowID) || ($0.owningApplication?.bundleIdentifier == "com.apple.dock" && ($0.title ?? "").hasPrefix("Wallpaper"))
        }
        let config = SCStreamConfiguration()
        config.width = display.width * 2
        config.height = display.height * 2
        if let crop {
            config.sourceRect = crop
            config.width = Int(crop.width * 2)
            config.height = Int(crop.height * 2)
        }
        let img = try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(display: display, including: windows), configuration: config)
        try NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])!.write(to: out)
        print("captured \(windows.count) windows")
    } catch { print("error: \(error)") }
    sem.signal()
}
sem.wait()
