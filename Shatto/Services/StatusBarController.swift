import AppKit
import KeyboardShortcuts

@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let preferencesWindowController = PreferencesWindowController()
    private var onCapture: ((CaptureMode) -> Void)?
    private var captureMenuItems: [CaptureMode: NSMenuItem] = [:]

    func install(onCapture: @escaping (CaptureMode) -> Void) {
        self.onCapture = onCapture

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "Shatto"
        )

        let menu = NSMenu()
        menu.delegate = self

        for mode in CaptureMode.allCases {
            let menuItem = NSMenuItem(
                title: mode.menuTitle,
                action: #selector(captureMenuItemClicked(_:)),
                keyEquivalent: ""
            )
            menuItem.target = self
            menuItem.representedObject = mode
            captureMenuItems[mode] = menuItem
            menu.addItem(menuItem)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(
            title: "Settings…",
            action: #selector(showPreferences),
            keyEquivalent: ""
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: "Quit Shatto",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))

        item.menu = menu
        statusItem = item
    }

    func menuWillOpen(_ menu: NSMenu) {
        for mode in CaptureMode.allCases {
            guard let menuItem = captureMenuItems[mode] else { continue }
            if let shortcut = KeyboardShortcuts.getShortcut(for: mode.shortcutName) {
                menuItem.title = "\(mode.menuTitle) (\(shortcut.description))"
            } else {
                menuItem.title = mode.menuTitle
            }
        }
    }

    @objc private func captureMenuItemClicked(_ sender: NSMenuItem) {
        guard let mode = sender.representedObject as? CaptureMode else { return }
        onCapture?(mode)
    }

    @objc private func showPreferences() {
        preferencesWindowController.show()
    }
}
