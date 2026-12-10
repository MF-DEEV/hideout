import AppKit
import ApplicationServices

/// The title of one window as Accessibility reports it. Chrome only marks a shared tab here.
struct AXWindowTitle: Equatable, Sendable {
    var ownerName: String
    var pid: Int32
    var title: String
}

enum AXWindowTitles {
    /// Titles of the windows of the running apps named in `owners`. Needs Accessibility;
    /// without it the list is empty. Accessibility only sees the current Space.
    @MainActor
    static func runningApps(named owners: Set<String>) -> [(name: String, pid: Int32)] {
        guard !owners.isEmpty else { return [] }
        return NSWorkspace.shared.runningApplications.compactMap { app in
            guard let name = app.localizedName, owners.contains(name), !app.isTerminated else { return nil }
            return (name, app.processIdentifier)
        }
    }

    /// Reads window titles over Accessibility. Safe off the main thread.
    static func snapshot(apps: [(name: String, pid: Int32)]) -> [AXWindowTitle] {
        guard !apps.isEmpty, AXIsProcessTrusted() else { return [] }
        var result: [AXWindowTitle] = []
        for (name, pid) in apps {
            let element = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(element, 0.2)
            var windows: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, kAXWindowsAttribute as CFString, &windows) == .success,
                let list = windows as? [AXUIElement]
            else { continue }
            for window in list {
                var title: CFTypeRef?
                if AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &title) == .success,
                    let text = title as? String, !text.isEmpty
                {
                    result.append(AXWindowTitle(ownerName: name, pid: pid, title: text))
                }
            }
        }
        return result
    }
}
