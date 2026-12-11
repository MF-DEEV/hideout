import SwiftUI

/// The notch surface. Collapsed: a thin black band that extends the notch, with a status dot on
/// the right. Expanded: the band drops down into a panel with Hideout's controls, outlined like
/// the rest of Hideout. Without a notch, the same thing is a small ink pill.
struct NotchView: View {
    let controller: NotchController
    @Environment(AppState.self) private var state
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let hasNotch = controller.geometry?.hasNotch ?? false
        let notchHeight = controller.geometry?.notch.height ?? 0
        Group {
            if controller.isExpanded {
                expanded(hasNotch: hasNotch, notchHeight: notchHeight)
            } else {
                collapsed(hasNotch: hasNotch)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .onHover { controller.hover($0) }
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: controller.isExpanded)
    }

    @ViewBuilder
    private func collapsed(hasNotch: Bool) -> some View {
        if hasNotch {
            ZStack(alignment: .trailing) {
                NotchShape(bottomRadius: 8)
                    .fill(.black)
                StatusDot(status: status)
                    .padding(.trailing, 9)
            }
            .onTapGesture { controller.setExpanded(true) }
        } else {
            StatusDot(status: status)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Brand.ink, in: Capsule())
                .overlay { Capsule().strokeBorder(Brand.paper, lineWidth: Brand.line) }
                .onTapGesture { controller.setExpanded(true) }
        }
    }

    @ViewBuilder
    private func expanded(hasNotch: Bool, notchHeight: CGFloat) -> some View {
        let content = VStack(alignment: .leading, spacing: 14) {
            HideoutControls()
            Rectangle().fill(Brand.hairline).frame(height: 1)
            HideoutFooter()
        }
        .padding(16)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: { height in
            controller.contentHeightChanged(height + (hasNotch ? notchHeight : 0))
        }
        if hasNotch {
            // Black like the notch it grows from, with the drawn outline below it.
            VStack(spacing: 0) {
                Color.clear.frame(height: notchHeight)
                content
            }
            .background(NotchShape(bottomRadius: 24).fill(.black))
            .overlay { NotchOutline(bottomRadius: 24).stroke(Brand.paper, lineWidth: Brand.line) }
            .brandSurface()
        } else {
            content
                .background(Brand.ink, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Brand.paper, lineWidth: Brand.line)
                }
                .brandSurface()
        }
    }

    private var status: HideoutStatus {
        HideoutStatus(isEnabled: state.isEnabled, session: state.monitor.session)
    }
}

/// A status light in the logo's two colors: a faint ring when off, a ring while watching, a dot
/// while sharing. Red only when something private is in front.
private struct StatusDot: View {
    @Environment(AppState.self) private var state
    let status: HideoutStatus

    var body: some View {
        let alerting = state.monitor.isSharing && state.watch.isAlerting
        ZStack {
            switch status {
            case _ where alerting:
                Circle().fill(Brand.alert)
            case .off:
                Circle().strokeBorder(Brand.faint, lineWidth: 1.5)
            case .watching:
                Circle().strokeBorder(Brand.paper, lineWidth: 1.5)
            case .manual, .sharing, .holding:
                Circle().fill(Brand.paper)
            }
        }
        .frame(width: 9, height: 9)
        .accessibilityElement()
        .accessibilityLabel(Text("Hideout: \(Text(status.title))"))
    }
}

/// A rectangle with square top corners and rounded bottom corners, like the notch itself.
struct NotchShape: Shape {
    var bottomRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(
            roundedRect: rect,
            cornerRadii: .init(
                topLeading: 0, bottomLeading: bottomRadius, bottomTrailing: bottomRadius, topTrailing: 0))
    }
}

/// The expanded notch's outline: down the sides and along the rounded bottom, open at the top
/// where it meets the screen edge.
struct NotchOutline: Shape {
    var bottomRadius: CGFloat

    func path(in full: CGRect) -> Path {
        // Inset so the whole line stays inside the panel.
        let inset = Brand.line / 2
        let rect = CGRect(
            x: full.minX + inset, y: full.minY, width: full.width - 2 * inset, height: full.height - inset)
        let r = min(bottomRadius, rect.width / 2, rect.height)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r))
        p.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.maxY), control: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY - r), control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return p
    }
}
