import AppKit

/// Where the notch is on a screen, or where a pill goes when there is none.
struct NotchGeometry: Equatable, Sendable {
    /// The hardware notch in screen coordinates (bottom-left origin), or a zero-width rect at
    /// the top center on screens without one.
    var notch: CGRect
    var screenFrame: CGRect
    var hasNotch: Bool { notch.width > 0 }

    /// Size of the collapsed shape: the notch plus a small ear on the right for the status dot.
    static let earWidth: CGFloat = 26
    static let pillSize = CGSize(width: 44, height: 22)
    static let expandedSize = CGSize(width: 340, height: 230)

    /// Notch rect from the free areas left and right of it (`auxiliaryTopLeftArea`/`Right`).
    static func make(
        screenFrame: CGRect, safeTop: CGFloat, leftArea: CGRect?, rightArea: CGRect?
    ) -> NotchGeometry {
        if safeTop > 0, let leftArea, let rightArea, rightArea.minX > leftArea.maxX {
            let notch = CGRect(
                x: leftArea.maxX, y: screenFrame.maxY - safeTop, width: rightArea.minX - leftArea.maxX, height: safeTop)
            return NotchGeometry(notch: notch, screenFrame: screenFrame)
        }
        let menuBar: CGFloat = 24
        return NotchGeometry(
            notch: CGRect(x: screenFrame.midX, y: screenFrame.maxY - menuBar, width: 0, height: menuBar),
            screenFrame: screenFrame)
    }

    static func make(for screen: NSScreen) -> NotchGeometry {
        make(
            screenFrame: screen.frame, safeTop: screen.safeAreaInsets.top,
            leftArea: screen.auxiliaryTopLeftArea, rightArea: screen.auxiliaryTopRightArea)
    }

    /// Window frame when collapsed.
    var collapsedFrame: CGRect {
        if hasNotch {
            return CGRect(
                x: notch.minX - Self.earWidth, y: notch.minY, width: notch.width + 2 * Self.earWidth,
                height: notch.height)
        }
        return CGRect(
            x: screenFrame.midX - Self.pillSize.width / 2,
            y: screenFrame.maxY - notch.height - Self.pillSize.height - 4,
            width: Self.pillSize.width, height: Self.pillSize.height)
    }

    /// Window frame when expanded: centered under the notch, top edge at the screen top
    /// (without a notch, just under the menu bar).
    func expandedFrame(height: CGFloat) -> CGRect {
        let width = max(Self.expandedSize.width, notch.width + 2 * Self.earWidth)
        let top = hasNotch ? screenFrame.maxY : screenFrame.maxY - notch.height - 4
        return CGRect(
            x: (hasNotch ? notch.midX : screenFrame.midX) - width / 2, y: top - height, width: width, height: height)
    }
}
