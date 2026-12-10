import Foundation
import Observation

@Observable
@MainActor
final class AppState {
    private enum Key {
        static let isEnabled = "isEnabled"
        static let finishedOnboarding = "finishedOnboarding"
    }

    private let defaults: UserDefaults
    let permissions: PermissionsModel

    /// Ghost reacts to screen sharing only while this is on.
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Key.isEnabled) }
    }

    /// Set once the user closes onboarding, with or without granting everything.
    var finishedOnboarding: Bool {
        didSet { defaults.set(finishedOnboarding, forKey: Key.finishedOnboarding) }
    }

    init(defaults: UserDefaults = .standard, permissions: PermissionsModel = PermissionsModel()) {
        self.defaults = defaults
        self.permissions = permissions
        defaults.register(defaults: [Key.isEnabled: true, Key.finishedOnboarding: false])
        isEnabled = defaults.bool(forKey: Key.isEnabled)
        finishedOnboarding = defaults.bool(forKey: Key.finishedOnboarding)
    }

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
