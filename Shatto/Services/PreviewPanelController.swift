import AppKit
import SwiftUI

@MainActor
final class PreviewPanelController {
    private var panel: NSPanel?
    private var dismissTask: Task<Void, Never>?

    private let panelSize = NSSize(width: 220, height: 160)
    private let screenPadding: CGFloat = 20
    private let autoDismissInterval: TimeInterval = 5

    func show(_ result: CaptureResult) {
        dismissTask?.cancel()

        let panel = panel ?? makePanel()
        self.panel = panel

        panel.contentView = NSHostingView(rootView: ThumbnailPreviewView(result: result))
        positionBottomRight(panel)
        panel.orderFrontRegardless()

        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(self?.autoDismissInterval ?? 5) * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    func hide() {
        dismissTask?.cancel()
        panel?.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary]
        return panel
    }

    private func positionBottomRight(_ panel: NSPanel) {
        guard let screenFrame = NSScreen.main?.visibleFrame else { return }
        let origin = NSPoint(
            x: screenFrame.maxX - panelSize.width - screenPadding,
            y: screenFrame.minY + screenPadding
        )
        panel.setFrame(NSRect(origin: origin, size: panelSize), display: true)
    }
}
