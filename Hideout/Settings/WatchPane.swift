import SwiftUI

/// What counts as sensitive while sharing, and how Hideout warns.
struct WatchPane: View {
    @Environment(AppState.self) private var state
    @State private var newPattern = ""

    var body: some View {
        let watch = state.watch
        Form {
            Section {
                Toggle("Warn when something private comes to the front", isOn: binding(\.isEnabled))
                Toggle("Play a sound", isOn: binding(\.playSound))
                    .disabled(!watch.settings.isEnabled)
                Toggle("Hide private apps again right away", isOn: binding(\.hideAgain))
                    .disabled(!watch.settings.isEnabled)
            } footer: {
                Text(
                    "Hideout warns about the apps on your private list and about windows whose title has one of the words below. If you bring an app back after Hideout hid it again, Hideout leaves it alone until the share ends."
                )
                .foregroundStyle(.secondary)
            }

            Section("Sensitive window titles") {
                ForEach(watch.settings.titlePatterns, id: \.self) { pattern in
                    HStack {
                        Text(pattern)
                        Spacer()
                        Button {
                            watch.updateSettings { $0.titlePatterns.removeAll { $0 == pattern } }
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Remove \(pattern)")
                    }
                }
                HStack {
                    TextField("Add a word, like .env", text: $newPattern)
                        .onSubmit(add)
                    Button("Add", action: add)
                        .disabled(newPattern.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func binding(_ keyPath: WritableKeyPath<WatchSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { state.watch.settings[keyPath: keyPath] },
            set: { value in state.watch.updateSettings { $0[keyPath: keyPath] = value } })
    }

    private func add() {
        let pattern = newPattern.trimmingCharacters(in: .whitespaces)
        guard !pattern.isEmpty, !state.watch.settings.titlePatterns.contains(pattern) else { return }
        state.watch.updateSettings { $0.titlePatterns.append(pattern) }
        newPattern = ""
    }
}
