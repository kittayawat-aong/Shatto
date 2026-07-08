import AppKit

@MainActor
final class StatusBarController: NSObject {
    private var statusItem: NSStatusItem?
    private let preferencesWindowController = PreferencesWindowController()

    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "Shatto"
        )

        let menu = NSMenu()

        let shortcutItem = NSMenuItem(
            title: "Change Shortcut…",
            action: #selector(showPreferences),
            keyEquivalent: ""
        )
        shortcutItem.target = self
        menu.addItem(shortcutItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: "Quit Shatto",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))

        item.menu = menu
        statusItem = item
    }

    @objc private func showPreferences() {
        preferencesWindowController.show()
    }
}
