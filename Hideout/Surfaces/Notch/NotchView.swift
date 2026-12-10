import SwiftUI

/// The notch surface. Collapsed: a thin black band that extends the notch, with a status dot on
/// the right. Expanded: the band drops down into a panel with Hideout's controls. Without a notch,
/// the same thing is a small glass pill.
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
                .glassEffect(.regular, in: .capsule)
                .onTapGesture { controller.setExpanded(true) }
        }
    }

    @ViewBuilder
    private func expanded(hasNotch: Bool, notchHeight: CGFloat) -> some View {
        // The switch's glass knob doesn't draw in this clear panel (macOS 26.6.2), so the notch
        // uses a power button instead.
        let content = VStack(alignment: .leading, spacing: 12) {
            HideoutControls(usesPowerButton: true)
            HideoutFooter()
        }
        .padding(16)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: { height in
            controller.contentHeightChanged(height + (hasNotch ? notchHeight : 0))
        }
        if hasNotch {
            VStack(spacing: 0) {
                Color.clear.frame(height: notchHeight)
                content
            }
            .background(NotchShape(bottomRadius: 24).fill(.black))
            .environment(\.colorScheme, .dark)
        } else {
            GlassEffectContainer {
                content
                    .glassEffect(.regular, in: .rect(cornerRadius: 24))
            }
        }
    }

    private var status: HideoutStatus {
        HideoutStatus(isEnabled: state.isEnabled, session: state.monitor.session)
    }
}

/// A status light: gray when off, green when watching, the accent color while sharing,
/// red when something private is in front.
private struct StatusDot: View {
    @Environment(AppState.self) private var state
    let status: HideoutStatus

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .accessibilityElement()
            .accessibilityLabel(Text("Hideout: \(Text(status.title))"))
    }

    private var color: Color {
        if state.monitor.isSharing, state.watch.isAlerting { return .red }
        switch status {
        case .off: return .gray
        case .watching: return .green
        case .manual, .sharing, .holding: return .accentColor
        }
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
