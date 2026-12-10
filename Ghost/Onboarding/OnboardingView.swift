import SwiftUI

/// First launch: what Ghost does, then the three things it needs from macOS.
struct OnboardingView: View {
    @Environment(AppState.self) private var state
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Image(systemName: "eye.slash.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("Set up Ghost")
                    .font(.largeTitle.weight(.semibold))
                Text(
                    "When you share your screen, Ghost turns on Do Not Disturb and can hide the apps you mark as private. It needs three things from macOS first. Nothing leaves your Mac."
                )
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 40)
            .padding(.top, 36)

            Form {
                Section {
                    ForEach(Permission.allCases) { PermissionRow(permission: $0) }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .frame(height: 260)

            HStack {
                Button("Set Up Later") { finish() }
                Spacer()
                Button("Done") { finish() }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!state.permissions.allGranted)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 560)
        .onAppear {
            state.permissions.beginWatching()
            WindowFront.raise(WindowID.onboarding)
        }
        .onDisappear {
            state.permissions.endWatching()
            // Closing the window counts as "later", but a restart for Screen Recording
            // should bring setup back.
            if !state.permissions.isRelaunching {
                state.finishedOnboarding = true
            }
        }
    }

    private func finish() {
        state.finishedOnboarding = true
        dismissWindow(id: WindowID.onboarding)
    }
}
