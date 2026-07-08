import AppKit
import SwiftUI
import KeyboardShortcuts

@MainActor
final class PreferencesWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var eventMonitor: Any?
    private let displayModel = ShortcutDisplayModel()

    func show() {
        // The app runs as an accessory (LSUIElement, no Dock icon), and accessory
        // apps can't reliably become the key window / steal keyboard focus.
        // Switching to .regular while this window is open fixes that; we switch
        // back to .accessory on close so the Dock icon doesn't linger.
        NSApp.setActivationPolicy(.regular)

        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 320, height: 160),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Shatto Preferences"
            window.contentView = NSHostingView(rootView: PreferencesView(model: displayModel))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }

        refreshDisplay()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        startCapturing()
    }

    private func refreshDisplay() {
        displayModel.text = KeyboardShortcuts.getShortcut(for: .captureRegion).map(describe) ?? "Not set"
    }

    // A hand-rolled capture instead of KeyboardShortcuts.Recorder: a local event
    // monitor fires for any keyDown reaching this app while the window is key,
    // regardless of which specific subview has first-responder status — sidesteps
    // the Recorder's own click-to-focus mechanism, which wasn't engaging reliably.
    private func startCapturing() {
        stopCapturing()
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return nil
        }
    }

    private func stopCapturing() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        eventMonitor = nil
    }

    private func handle(_ event: NSEvent) {
        if event.keyCode == 53 { // esc — just close, don't record
            window?.close()
            return
        }

        let key = KeyboardShortcuts.Key(rawValue: Int(event.keyCode))
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !modifiers.isEmpty else {
            displayModel.text = "Needs at least one modifier key (⌘⌥⌃⇧)"
            return
        }

        let shortcut = KeyboardShortcuts.Shortcut(key, modifiers: modifiers)
        KeyboardShortcuts.setShortcut(shortcut, for: .captureRegion)
        displayModel.text = describe(shortcut)
    }

    private func describe(_ shortcut: KeyboardShortcuts.Shortcut) -> String {
        shortcut.description
    }

    func windowWillClose(_ notification: Notification) {
        stopCapturing()
        NSApp.setActivationPolicy(.accessory)
    }
}

@MainActor
private final class ShortcutDisplayModel: ObservableObject {
    @Published var text = ""
}

private struct PreferencesView: View {
    @ObservedObject var model: ShortcutDisplayModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Capture Region Shortcut")
                .font(.headline)
            Text(model.text)
                .font(.system(.body, design: .monospaced))
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Color(nsColor: .textBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            Text("Press any key combination — it saves instantly.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 320)
    }
}
