import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Turns manual mode on, or ends the current share. Works with every surface, including "none".
    static let startHideout = Self("startHideout", default: .init(.g, modifiers: [.control, .option, .command]))
}

extension KeyboardShortcuts.Name {
    /// Hides the private apps while sharing. ⌃⌥⌘H would clash with Zoom's "hide controls".
    static let hidePrivateApps = Self("hidePrivateApps", default: .init(.p, modifiers: [.control, .option, .command]))
}
