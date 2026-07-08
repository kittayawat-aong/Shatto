import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    // macOS's own screenshot shortcuts all live under ⌘⇧ (⌘⇧3/4/5, or a user remap
    // that keeps the ⌘⇧ prefix) — ⌃⌘ avoids colliding with that whole family.
    static let captureRegion = Self("captureRegion", default: .init(.three, modifiers: [.command, .control]))
}

enum HotkeyManager {
    static func register(onTrigger: @escaping () -> Void) {
        KeyboardShortcuts.onKeyUp(for: .captureRegion) {
            onTrigger()
        }
    }
}
