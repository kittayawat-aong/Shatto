import AppKit
import SwiftUI
import KeyboardShortcuts

@MainActor
final class StatusBarController {
    private var statusItem: NSStatusItem?

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "Shatto"
        )

        let menu = NSMenu()

        let recorderItem = NSMenuItem()
        let recorderView = NSHostingView(rootView: RecorderMenuContent())
        recorderView.frame = NSRect(x: 0, y: 0, width: 240, height: 36)
        recorderItem.view = recorderView
        menu.addItem(recorderItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: "Quit Shatto",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))

        item.menu = menu
        statusItem = item
    }
}

private struct RecorderMenuContent: View {
    var body: some View {
        HStack {
            Text("Capture Region")
            Spacer()
            KeyboardShortcuts.Recorder(for: .captureRegion)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}
