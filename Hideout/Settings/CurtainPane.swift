import AppKit
import KeyboardShortcuts
import SwiftUI
import UniformTypeIdentifiers

/// The private list: which apps Hideout hides and how.
struct CurtainPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let curtain = state.curtain
        VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .center, spacing: 20) {
                GhostView(pose: .shh)
                    .frame(width: 110, height: 88)
                Text("Hideout hides these when you share, except the app you're sharing from.")
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BrandSection(
                footer: Text(
                    "Also when you press Start Hideout. Show Hidden Apps brings them back early, and they come back by themselves when sharing ends."
                )
            ) {
                Toggle(
                    "Hide them as soon as you start sharing",
                    isOn: Binding(
                        get: { curtain.settings.hideWhenSharingStarts },
                        set: { value in curtain.updateSettings { $0.hideWhenSharingStarts = value } }))
            }
            BrandSection(title: "Private apps") {
                ForEach(curtain.settings.rules) { rule in
                    RuleRow(rule: rule)
                }
            }
            Button("Add App…", action: addApp)
                .buttonStyle(.brand)

            BrandSection(footer: Text("The cover shows your wallpaper over the icons until sharing ends.")) {
                Toggle(
                    "Cover desktop icons",
                    isOn: Binding(
                        get: { curtain.settings.coverDesktop },
                        set: { value in curtain.updateSettings { $0.coverDesktop = value } }))
                BrandRow(title: Text("Hide Private Apps")) {
                    KeyboardShortcuts.Recorder(for: .hidePrivateApps)
                }
            }
        }
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "Add")
        NSApp.activate()
        guard panel.runModal() == .OK else { return }
        let curtain = state.curtain
        for url in panel.urls {
            guard let bundle = Bundle(url: url), let bundleID = bundle.bundleIdentifier,
                !curtain.settings.rules.contains(where: { $0.bundleID == bundleID })
            else { continue }
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            curtain.updateSettings { $0.rules.append(CurtainRule(bundleID: bundleID, name: name, action: .hideApp)) }
        }
    }
}

private struct RuleRow: View {
    @Environment(AppState.self) private var state
    let rule: CurtainRule

    var body: some View {
        let curtain = state.curtain
        HStack(spacing: 12) {
            AppIcon(bundleID: rule.bundleID)
            Toggle(
                isOn: Binding(
                    get: { rule.isEnabled },
                    set: { value in
                        curtain.updateSettings { settings in
                            if let index = settings.rules.firstIndex(where: { $0.id == rule.id }) {
                                settings.rules[index].isEnabled = value
                            }
                        }
                    })
            ) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rule.name)
                    Group {
                        if NSWorkspace.shared.urlForApplication(withBundleIdentifier: rule.bundleID) == nil {
                            Text("Not installed")
                        } else {
                            Text(rule.action == .hideApp ? "Hide the app" : "Minimize private and bank windows")
                        }
                    }
                    .font(.callout)
                    .foregroundStyle(Brand.mute)
                }
            }
            Button {
                curtain.updateSettings { $0.rules.removeAll { $0.id == rule.id } }
            } label: {
                Image(systemName: "minus.circle")
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Brand.mute)
            .help("Remove \(rule.name)")
            .accessibilityLabel("Remove \(rule.name)")
        }
    }
}

private struct AppIcon: View {
    let bundleID: String

    var body: some View {
        Group {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
            } else {
                Image(systemName: "app.dashed")
                    .resizable()
                    .foregroundStyle(Brand.mute)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}
