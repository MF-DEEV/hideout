import SwiftUI

/// What counts as sensitive while sharing, and how Hideout warns.
struct WatchPane: View {
    @Environment(AppState.self) private var state
    @State private var newPattern = ""

    var body: some View {
        let watch = state.watch
        VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .center, spacing: 20) {
                GhostView(pose: .alarm)
                    .frame(width: 100, height: 96)
                Text("If something private comes to the front while you share, Hideout warns you.")
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            BrandSection(
                footer: Text(
                    "Hideout warns about the apps on your private list and about windows whose title has one of the words below. If you bring an app back after Hideout hid it again, Hideout leaves it alone until the share ends."
                )
            ) {
                Toggle("Warn when something private comes to the front", isOn: binding(\.isEnabled))
                Toggle("Play a sound", isOn: binding(\.playSound))
                    .disabled(!watch.settings.isEnabled)
                Toggle("Hide private apps again right away", isOn: binding(\.hideAgain))
                    .disabled(!watch.settings.isEnabled)
            }

            BrandSection(title: "Sensitive window titles") {
                ForEach(watch.settings.titlePatterns, id: \.self) { pattern in
                    HStack {
                        Text(pattern)
                            .font(.body.monospaced())
                        Spacer()
                        Button {
                            watch.updateSettings { $0.titlePatterns.removeAll { $0 == pattern } }
                        } label: {
                            Image(systemName: "minus.circle")
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Brand.mute)
                        .accessibilityLabel("Remove \(pattern)")
                    }
                }
                HStack(spacing: 10) {
                    TextField("Add a word, like .env", text: $newPattern)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .overlay {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Brand.hairline, lineWidth: Brand.line)
                        }
                        .onSubmit(add)
                    Button("Add", action: add)
                        .buttonStyle(BrandButtonStyle(kind: .outline, compact: true))
                        .disabled(newPattern.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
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
