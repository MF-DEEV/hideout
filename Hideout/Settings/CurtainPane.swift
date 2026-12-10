import AppKit
import KeyboardShortcuts
import SwiftUI
import UniformTypeIdentifiers

/// The private list: which apps Hideout hides and how.
struct CurtainPane: View {
    @Environment(AppState.self) private var state

    var body: some View {
        let curtain = state.curtain
        Form {
            Section {
                ForEach(curtain.settings.rules) { rule in
                    RuleRow(rule: rule)
                }
                .onDelete { offsets in
                    curtain.updateSettings { $0.rules.remove(atOffsets: offsets) }
                }
            } header: {
                Text("Private apps")
            } footer: {
                HStack {
                    Text("Hideout never hides the app you're sharing from.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Add App…", action: addApp)
                }
            }

            Section {
                Toggle(
                    "Cover desktop icons",
                    isOn: Binding(
                        get: { curtain.settings.coverDesktop },
                        set: { value in curtain.updateSettings { $0.coverDesktop = value } }))
                KeyboardShortcuts.Recorder("Hide Private Apps", name: .hidePrivateApps)
            } footer: {
                Text("The cover shows your wallpaper over the icons until sharing ends.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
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
        HStack(spacing: 10) {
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
                Text(rule.name)
                if NSWorkspace.shared.urlForApplication(withBundleIdentifier: rule.bundleID) == nil {
                    Text("Not installed")
                } else {
                    Text(rule.action == .hideApp ? "Hide the app" : "Minimize private and bank windows")
                }
            }
            Button {
                curtain.updateSettings { $0.rules.removeAll { $0.id == rule.id } }
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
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
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}
