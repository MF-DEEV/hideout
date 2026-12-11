import SwiftUI

/// First launch: what Hideout does, then the three things it needs from macOS.
struct OnboardingView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 22) {
                GhostView(pose: state.permissions.allGranted ? .lean : .wave)
                    .frame(width: 130, height: 100)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Set up Hideout")
                        .font(Brand.display(30))
                        .accessibilityAddTraits(.isHeader)
                    Text(
                        "When you share your screen, Hideout turns on Do Not Disturb and can hide the apps you mark as private. It needs three things from macOS first. Nothing leaves your Mac."
                    )
                    .foregroundStyle(Brand.mute)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 44)

            BrandSection {
                ForEach(Permission.allCases) { PermissionRow(permission: $0) }
            }
            .padding(.horizontal, 32)
            .padding(.top, 28)

            HStack {
                Button("Set Up Later") { finish() }
                    .buttonStyle(.brandPlain)
                Spacer()
                Button("Done") { finish() }
                    .buttonStyle(.brandSolid)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!state.permissions.allGranted)
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 26)
        }
        .frame(width: 600)
        .background(Brand.ink)
        .brandSurface()
        .onAppear { state.permissions.beginWatching() }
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
        AppWindows.close(.onboarding)
    }
}
