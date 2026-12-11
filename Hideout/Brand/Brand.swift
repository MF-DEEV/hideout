import AppKit
import CoreText
import SwiftUI

/// Hideout's look, shared with the website (site/): the logo's ink, an off-white line, Bungee
/// for headings and the system font for everything you read. Red appears only when something
/// private is on screen.
enum Brand {
    static let ink = Color(red: 14 / 255, green: 17 / 255, blue: 22 / 255)
    static let ink2 = Color(red: 22 / 255, green: 26 / 255, blue: 33 / 255)
    static let paper = Color(red: 242 / 255, green: 241 / 255, blue: 236 / 255)
    static let mute = Color(red: 169 / 255, green: 173 / 255, blue: 180 / 255)
    static let faint = Color(red: 91 / 255, green: 97 / 255, blue: 107 / 255)
    /// Lines between rows and around quiet frames.
    static let hairline = paper.opacity(0.16)
    /// The one color: something private is in front while you share.
    static let alert = Color(red: 1, green: 0.32, blue: 0.27)

    static let nsInk = NSColor(red: 14 / 255, green: 17 / 255, blue: 22 / 255, alpha: 1)
    static let nsPaper = NSColor(red: 242 / 255, green: 241 / 255, blue: 236 / 255, alpha: 1)
    static let nsAlert = NSColor(red: 1, green: 0.32, blue: 0.27, alpha: 1)

    /// Line width of drawn frames, in points.
    static let line: CGFloat = 1.5
    static let radius: CGFloat = 14

    static let displayFontName = "Bungee-Regular"

    /// Bungee, the website's heading face. Falls back to a heavy rounded system font if the
    /// bundled file didn't register.
    @MainActor
    static func display(_ size: CGFloat) -> Font {
        fontsRegistered && NSFont(name: displayFontName, size: size) != nil
            ? .custom(displayFontName, fixedSize: size)
            : .system(size: size, weight: .black, design: .rounded)
    }

    @MainActor private static var fontsRegistered = false

    /// Registers the bundled Bungee (SIL Open Font License, Resources/Fonts/OFL.txt) for this
    /// process. Safe to call more than once.
    @MainActor
    @discardableResult
    static func registerFonts(bundle: Bundle = .main) -> Bool {
        if fontsRegistered { return true }
        guard let url = bundle.url(forResource: "Bungee-Regular", withExtension: "ttf") else { return false }
        var error: Unmanaged<CFError>?
        let ok = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        // Already registered (a second call from tests) counts as done.
        fontsRegistered = ok || NSFont(name: displayFontName, size: 12) != nil
        return fontsRegistered
    }
}

// MARK: - Buttons

/// The website's pill buttons: an outline (or a solid fill) that sits on a little ledge and
/// presses down when clicked.
struct BrandButtonStyle: ButtonStyle {
    enum Kind {
        /// Off-white fill, ink text: the one main action.
        case solid
        /// Outlined.
        case outline
        /// Text only, for quiet actions like Quit.
        case plain
    }

    var kind: Kind = .outline
    var fullWidth = false
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        BrandButtonBody(configuration: configuration, kind: kind, fullWidth: fullWidth, compact: compact)
    }
}

private struct BrandButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: BrandButtonStyle.Kind
    let fullWidth: Bool
    let compact: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    var body: some View {
        let pressed = configuration.isPressed
        let lift: CGFloat = kind == .plain ? 0 : (pressed ? 0 : (hovering ? 4 : 3))
        let shape = Capsule(style: .continuous)
        configuration.label
            .font(.system(size: compact ? 12 : 13, weight: .semibold))
            .foregroundStyle(kind == .solid ? Brand.ink : Brand.paper)
            .padding(.horizontal, kind == .plain ? 6 : (compact ? 12 : 16))
            .frame(minHeight: compact ? 28 : 34)
            .frame(maxWidth: fullWidth ? .infinity : nil, alignment: .leading)
            .background {
                switch kind {
                case .solid: shape.fill(Brand.paper)
                case .outline: shape.fill(Brand.ink)
                case .plain: Color.clear
                }
            }
            .overlay {
                if kind == .outline { shape.strokeBorder(Brand.paper, lineWidth: Brand.line) }
            }
            .background {
                // The ledge under the pill.
                if kind != .plain {
                    shape.fill(kind == .solid ? Brand.mute : Brand.paper).offset(y: lift)
                }
            }
            .offset(y: kind == .plain ? 0 : -lift)
            .padding(.bottom, kind == .plain ? 0 : 4)
            .contentShape(shape)
            .opacity(isEnabled ? 1 : 0.4)
            .onHover { hovering = $0 && isEnabled }
            .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.55), value: lift)
    }
}

extension ButtonStyle where Self == BrandButtonStyle {
    static var brand: BrandButtonStyle { BrandButtonStyle() }
    static var brandSolid: BrandButtonStyle { BrandButtonStyle(kind: .solid) }
    static var brandPlain: BrandButtonStyle { BrandButtonStyle(kind: .plain) }
}

// MARK: - Toggle

/// An outlined capsule switch: the knob slides right and fills in when on.
struct BrandToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        BrandToggle(configuration: configuration)
    }
}

private struct BrandToggle: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            configuration.label
                .frame(maxWidth: .infinity, alignment: .leading)
            BrandSwitch(isOn: configuration.$isOn)
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .onTapGesture { if isEnabled { configuration.isOn.toggle() } }
        .opacity(isEnabled ? 1 : 0.4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? Text("On") : Text("Off"))
        .accessibilityAction { if isEnabled { configuration.isOn.toggle() } }
    }
}

/// The switch on its own: an outlined capsule whose knob slides right and fills in when on.
struct BrandSwitch: View {
    @Binding var isOn: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule().fill(isOn ? Brand.paper : Brand.ink)
            Capsule().strokeBorder(Brand.paper, lineWidth: Brand.line)
            Circle()
                .fill(isOn ? Brand.ink : Brand.paper)
                .padding(4)
        }
        .frame(width: 38, height: 22)
        .contentShape(Capsule())
        .onTapGesture { if isEnabled { isOn.toggle() } }
        .opacity(isEnabled ? 1 : 0.4)
        .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.6), value: isOn)
        .accessibilityElement()
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? Text("On") : Text("Off"))
        .accessibilityAction { if isEnabled { isOn.toggle() } }
    }
}

extension ToggleStyle where Self == BrandToggleStyle {
    static var brand: BrandToggleStyle { BrandToggleStyle() }
}

// MARK: - Keys

/// A keyboard shortcut drawn as keys, like on the website: ⌃ ⌥ ⌘ G.
struct KeyCaps: View {
    let shortcut: String
    var size: CGFloat = 11

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(Self.keys(in: shortcut).enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.system(size: size, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 4)
                    .frame(minWidth: size * 1.8, minHeight: size * 1.8)
                    .overlay {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(.foreground, lineWidth: 1)
                    }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(shortcut))
    }

    /// "⌃⌥⌘G" → ["⌃", "⌥", "⌘", "G"]; "⌘Space" → ["⌘", "Space"].
    static func keys(in shortcut: String) -> [String] {
        let modifiers: Set<Character> = ["⌃", "⌥", "⇧", "⌘"]
        var keys: [String] = []
        var rest = Substring(shortcut)
        while let first = rest.first, modifiers.contains(first) {
            keys.append(String(first))
            rest = rest.dropFirst()
        }
        if !rest.isEmpty { keys.append(String(rest)) }
        return keys
    }
}

// MARK: - Sections

/// A titled group of rows in a drawn frame, the app's version of a grouped Form section.
struct BrandSection<Content: View>: View {
    var title: LocalizedStringKey?
    var footer: Text?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(Brand.display(12))
                    .foregroundStyle(Brand.mute)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 0) {
                Group(subviews: content) { rows in
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        if index > 0 { Rectangle().fill(Brand.hairline).frame(height: 1) }
                        row.padding(.vertical, 10)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 2)
            .background(Brand.ink2, in: RoundedRectangle(cornerRadius: Brand.radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Brand.radius, style: .continuous)
                    .strokeBorder(Brand.paper.opacity(0.85), lineWidth: Brand.line)
            }
            if let footer {
                footer
                    .font(.callout)
                    .foregroundStyle(Brand.mute)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A row with a label (and an optional second line) on the left and a value or control on
/// the right.
struct BrandRow<Trailing: View>: View {
    let title: Text
    var detail: Text?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                title.foregroundStyle(Brand.paper)
                if let detail {
                    detail.font(.callout).foregroundStyle(Brand.mute)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// The ink background every Hideout surface sits on, always dark.
    func brandSurface() -> some View {
        self
            .tint(Brand.paper)
            .toggleStyle(.brand)
            .foregroundStyle(Brand.paper)
            .environment(\.colorScheme, .dark)
    }
}
