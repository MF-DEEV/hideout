import Foundation

/// A running app as the curtain sees it.
struct CurtainApp: Equatable, Sendable {
    var bundleID: String
    var pid: Int32
    var isHidden: Bool
}

/// Which apps to hide and which apps to search for matching windows. Pure, so it's testable.
struct CurtainPlan: Equatable, Sendable {
    var appsToHide: [CurtainApp] = []
    var appsToSearch: [(app: CurtainApp, rule: CurtainRule)] = []

    static func == (lhs: CurtainPlan, rhs: CurtainPlan) -> Bool {
        lhs.appsToHide == rhs.appsToHide
            && lhs.appsToSearch.map(\.app) == rhs.appsToSearch.map(\.app)
            && lhs.appsToSearch.map(\.rule) == rhs.appsToSearch.map(\.rule)
    }

    /// - Parameters:
    ///   - protectedPIDs: the apps doing the sharing and Hideout itself. Never hidden.
    static func make(rules: [CurtainRule], running: [CurtainApp], protectedPIDs: Set<Int32>) -> CurtainPlan {
        var plan = CurtainPlan()
        for rule in rules where rule.isEnabled {
            for app in running where app.bundleID == rule.bundleID && !protectedPIDs.contains(app.pid) {
                switch rule.action {
                case .hideApp:
                    // An app the user hid already is left alone and not restored later.
                    if !app.isHidden { plan.appsToHide.append(app) }
                case .minimizeMatching:
                    if !app.isHidden { plan.appsToSearch.append((app, rule)) }
                }
            }
        }
        return plan
    }
}

/// Finds the window server's number for an Accessibility window by comparing frames,
/// since there's no public API that links the two.
enum WindowIdentity {
    /// The first window of `pid` with this frame that isn't in `claimed`. Two windows can share a
    /// frame (two zoomed browser windows), so callers claim each number they use.
    static func number(
        forFrame frame: CGRect, pid: Int32, in windows: [WindowInfo], excluding claimed: Set<Int> = [],
        tolerance: Double = 1
    ) -> Int? {
        windows.first { window in
            window.ownerPID == pid && window.layer == 0 && !claimed.contains(window.number)
                && sameFrame(window, frame, tolerance: tolerance)
        }?.number
    }

    static func sameFrame(_ window: WindowInfo, _ frame: CGRect, tolerance: Double = 1) -> Bool {
        abs(window.x - frame.origin.x) <= tolerance && abs(window.y - frame.origin.y) <= tolerance
            && abs(window.width - frame.width) <= tolerance && abs(window.height - frame.height) <= tolerance
    }

    static func sameFrame(_ a: CGRect, _ b: CGRect, tolerance: Double = 1) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }

    /// After a crash only the journal is left. Restore a minimized window only when exactly one
    /// minimized window of the app has the recorded frame; otherwise it could be the user's own.
    static func uniqueMatch(for frame: CGRect, among minimizedFrames: [CGRect]) -> Int? {
        let matches = minimizedFrames.indices.filter { sameFrame(minimizedFrames[$0], frame) }
        return matches.count == 1 ? matches[0] : nil
    }
}
