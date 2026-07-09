import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    // Matches macOS's own ⌘⇧3 "capture full screen" exactly. Intentional:
    // the user explicitly accepted the collision risk with the system
    // shortcut and will disable the system default themselves if needed.
    static let captureFullScreen = Self(
        "captureFullScreen",
        default: .init(.three, modifiers: [.command, .shift])
    )

    // Matches macOS's own ⌘⇧4 "capture region" exactly. Intentional default
    // change from the previous ⌃⌘3.
    static let captureRegion = Self(
        "captureRegion",
        default: .init(.four, modifiers: [.command, .shift])
    )

    // macOS has no single-key native equivalent for window capture (it's a
    // sub-mode reached via ⌘⇧4 then Space). ⌃⌘5 avoids colliding with
    // macOS's own ⌘⇧5 "screenshot options toolbar" shortcut while staying
    // thematically adjacent to it.
    static let captureWindow = Self(
        "captureWindow",
        default: .init(.five, modifiers: [.control, .command])
    )
}

extension CaptureMode {
    /// The `KeyboardShortcuts.Name` this mode's global shortcut is registered under.
    var shortcutName: KeyboardShortcuts.Name {
        switch self {
        case .fullScreen: return .captureFullScreen
        case .region: return .captureRegion
        case .window: return .captureWindow
        }
    }
}

enum HotkeyManager {
    static func register(onTrigger: @escaping (CaptureMode) -> Void) {
        KeyboardShortcuts.onKeyUp(for: .captureFullScreen) {
            onTrigger(.fullScreen)
        }
        KeyboardShortcuts.onKeyUp(for: .captureRegion) {
            onTrigger(.region)
        }
        KeyboardShortcuts.onKeyUp(for: .captureWindow) {
            onTrigger(.window)
        }
    }
}
