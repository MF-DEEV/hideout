import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Turns manual mode on, or ends the current share. Works with every surface, including "none".
    static let goGhost = Self("goGhost", default: .init(.g, modifiers: [.control, .option, .command]))
}
