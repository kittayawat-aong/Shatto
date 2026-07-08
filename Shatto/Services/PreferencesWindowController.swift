import AppKit
import SwiftUI
import KeyboardShortcuts

@MainActor
final class PreferencesWindowController {
    private var window: NSWindow?

    func show() {
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 280, height: 100),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Shatto Preferences"
            window.contentView = NSHostingView(rootView: PreferencesView())
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

private struct PreferencesView: View {
    var body: some View {
        Form {
            KeyboardShortcuts.Recorder("Capture Region:", name: .captureRegion)
        }
        .padding(20)
        .frame(width: 280)
    }
}
