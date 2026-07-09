import AppKit
import SwiftUI

@MainActor
final class PreviewPanelController {
    private var panel: NSPanel?
    private var dismissTask: Task<Void, Never>?
    private var pendingResult: CaptureResult?
    private let persistence = CapturePersistenceService()

    private let panelSize = NSSize(width: 250, height: 195)
    private let screenPadding: CGFloat = 20

    func show(_ result: CaptureResult) {
        dismissTask?.cancel()
        resolveOutgoingIfNeeded()

        pendingResult = result
        let panel = panel ?? makePanel()
        self.panel = panel

        panel.contentView = NSHostingView(
            rootView: ThumbnailPreviewView(
                result: result,
                onClose: { [weak self] in self?.discardAndHide() },
                onSave: { [weak self] in self?.saveAndHide() },
                onCopyImage: { [weak self] in self?.copyImage() },
                onCopyPath: { [weak self] in self?.copyPath() }
            )
        )
        positionBottomRight(panel)
        panel.orderFrontRegardless()

        scheduleAutoDismiss()
    }

    private func discardAndHide() {
        dismissTask?.cancel()
        guard let result = pendingResult else { return }
        persistence.discardTempFile(result)
        pendingResult = nil
        panel?.orderOut(nil)
    }

    private func saveAndHide() {
        dismissTask?.cancel()
        guard let result = pendingResult else { return }
        try? persistence.save(result, to: PreviewSettingsStore.shared.saveDirectory)
        pendingResult = nil
        panel?.orderOut(nil)
    }

    private func resolveOutgoingIfNeeded() {
        guard let outgoing = pendingResult else { return }
        try? persistence.save(outgoing, to: PreviewSettingsStore.shared.saveDirectory)
        pendingResult = nil
    }

    private func copyImage() {
        guard let result = pendingResult else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([result.image])
    }

    private func copyPath() {
        guard let result = pendingResult else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(result.fileURL.path, forType: .string)
    }

    private func scheduleAutoDismiss() {
        let duration = PreviewSettingsStore.shared.dismissDuration
        guard duration != .never else { return }

        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration.rawValue * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.saveAndHide()
        }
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
