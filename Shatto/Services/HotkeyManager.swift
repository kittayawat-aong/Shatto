import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let captureRegion = Self("captureRegion", default: .init(.two, modifiers: [.command, .shift]))
}

enum HotkeyManager {
    static func register(onTrigger: @escaping () -> Void) {
        KeyboardShortcuts.onKeyUp(for: .captureRegion) {
            onTrigger()
        }
    }
}
