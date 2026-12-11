import SwiftUI

/// Settings: a drawn sidebar of panes and the pane on the right, on Hideout's ink.
struct SettingsView: View {
    @State private var selection: SettingsPane = .general
    @FocusState private var sidebarFocused: Bool

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                LogoMark()
                    .frame(width: 150)
                    .padding(.leading, 6)
                    .padding(.bottom, 22)
                ForEach(SettingsPane.allCases) { pane in
                    SidebarItem(pane: pane, isSelected: pane == selection) { selection = pane }
                }
                Spacer()
            }
            .padding(.top, 52)
            .padding(.horizontal, 14)
            .frame(width: 210)
            .focusable()
            .focused($sidebarFocused)
            .focusEffectDisabled()
            .onKeyPress(.upArrow) { move(-1) }
            .onKeyPress(.downArrow) { move(1) }

            Rectangle().fill(Brand.hairline).frame(width: 1)

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    Text(selection.title)
                        .font(Brand.display(26))
                        .accessibilityAddTraits(.isHeader)
                    SettingsPaneView(pane: selection)
                }
                .padding(.horizontal, 32)
                .padding(.top, 48)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
            .id(selection)
        }
        .frame(minWidth: 720, minHeight: 480)
        .background(Brand.ink)
        .brandSurface()
        .onAppear { sidebarFocused = true }
    }

    private func move(_ step: Int) -> KeyPress.Result {
        let all = SettingsPane.allCases
        guard let index = all.firstIndex(of: selection) else { return .ignored }
        let next = index + step
        guard all.indices.contains(next) else { return .handled }
        selection = all[next]
        return .handled
    }
}

private struct SidebarItem: View {
    let pane: SettingsPane
    let isSelected: Bool
    let select: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: select) {
            HStack(spacing: 10) {
                Image(systemName: pane.symbol)
                    .frame(width: 20)
                Text(pane.title)
                    .font(.body.weight(.medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? Brand.ink : Brand.paper)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background {
                Capsule(style: .continuous)
                    .fill(isSelected ? Brand.paper : (hovering ? Brand.paper.opacity(0.08) : .clear))
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct SettingsPaneView: View {
    let pane: SettingsPane

    var body: some View {
        switch pane {
        case .general: GeneralPane()
        case .detection: DetectionPane()
        case .quiet: QuietPane()
        case .curtain: CurtainPane()
        case .watch: WatchPane()
        case .permissions: PermissionsPane()
        case .about: AboutPane()
        }
    }
}

private struct PermissionsPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            BrandSection(
                footer: Text(
                    "Without Screen Recording, Hideout can still hide whole apps, and you can start it by hand.")
            ) {
                ForEach(Permission.allCases) { PermissionRow(permission: $0) }
            }
            Button("Show Setup Again…") { AppWindows.show(.onboarding, state: state) }
                .buttonStyle(.brand)
        }
        .onAppear { state.permissions.beginWatching() }
        .onDisappear { state.permissions.endWatching() }
    }
}

private struct AboutPane: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            GhostView(pose: .peek)
                .frame(width: 220)
            BrandSection(footer: Text("Hideout is free and open source. It sends nothing anywhere.")) {
                BrandRow(title: Text("Version")) { Text(version).foregroundStyle(Brand.mute) }
                BrandRow(title: Text("License")) { Text("MIT").foregroundStyle(Brand.mute) }
                BrandRow(title: Text("Headings"), detail: Text("Bungee, SIL Open Font License")) { EmptyView() }
            }
            HStack(spacing: 12) {
                Link("Website", destination: URL(string: "https://hideout-mac.vercel.app")!)
                Link("GitHub", destination: URL(string: "https://github.com/MF-DEEV/hideout")!)
            }
            .buttonStyle(.brand)
        }
    }
}
