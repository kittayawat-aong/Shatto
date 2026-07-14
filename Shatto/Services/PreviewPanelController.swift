import AppKit
import SwiftUI

@MainActor
final class PreviewPanelController {
    private var panel: NSPanel?
    private var dismissTask: Task<Void, Never>?
    private var pendingResult: CaptureResult?
    private let persistence = CapturePersistenceService()
    private var wakeObserver: NSObjectProtocol?

    private let panelSize = NSSize(width: 250, height: 195)
    private let screenPadding: CGFloat = 20

    /// Backoff schedule (seconds) for re-attempting to position/show the
    /// panel when the screen list isn't resolved yet. Sleep/wake and
    /// display-reconfiguration events can take well over a second to settle
    /// (external monitor renegotiation, etc.), so a single short retry
    /// isn't always enough — keep trying for a few seconds before giving up.
    private let retryDelays: [TimeInterval] = [0.2, 0.5, 1.0, 2.0]

    init() {
        // Belt-and-suspenders alongside hidesOnDeactivate = false: if the
        // system wakes while a preview is up (or right as one is about to
        // show), re-assert its position and front-ness explicitly rather
        // than trusting whatever state the panel settled into.
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reassertPanelAfterWake()
            }
        }
    }

    deinit {
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
    }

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
        if !positionBottomRight(panel) {
            // NSScreen.main can be transiently unavailable right after a
            // sleep/wake or display-reconfiguration event (e.g. resuming
            // with only an external monitor attached) — the screen list
            // hasn't caught up yet. Keep retrying with backoff instead of
            // leaving the panel at its stale/zero frame, invisible on no
            // screen.
            retryPositioning(panel, attempt: 0)
        }
        panel.orderFrontRegardless()

        scheduleAutoDismiss()
    }

    private func retryPositioning(_ panel: NSPanel, attempt: Int) {
        guard attempt < retryDelays.count else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + retryDelays[attempt]) { [weak self, weak panel] in
            guard let self, let panel else { return }
            if self.positionBottomRight(panel) {
                panel.orderFrontRegardless()
            } else {
                self.retryPositioning(panel, attempt: attempt + 1)
            }
        }
    }

    /// Re-asserts the panel's position and front-ness on system wake. Only
    /// acts while a result is still pending (i.e. the panel is supposed to
    /// be visible) — otherwise this would resurrect a panel the user
    /// already dismissed.
    private func reassertPanelAfterWake() {
        guard let panel, pendingResult != nil else { return }
        if positionBottomRight(panel) {
            panel.orderFrontRegardless()
        } else {
            retryPositioning(panel, attempt: 0)
        }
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
        // NSPanel defaults hidesOnDeactivate to true (unlike NSWindow). This
        // app never activates (LSUIElement, nonactivating panel), but the
        // system rebroadcasts app activate/deactivate state to every running
        // process around sleep/wake — which trips hidesOnDeactivate and
        // hides the panel the instant it's ordered front. That's why the
        // panel goes missing specifically after sleep/wake even though the
        // capture itself (a separate `screencapture` process) still works.
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        return panel
    }

    /// Returns `false` if the panel couldn't be repositioned (screen info
    /// not yet resolved), so the caller can retry rather than showing the
    /// panel at a stale/off-screen frame.
    @discardableResult
    private func positionBottomRight(_ panel: NSPanel) -> Bool {
        guard let screenFrame = NSScreen.main?.visibleFrame else { return false }
        let origin = NSPoint(
            x: screenFrame.maxX - panelSize.width - screenPadding,
            y: screenFrame.minY + screenPadding
        )
        panel.setFrame(NSRect(origin: origin, size: panelSize), display: true)
        return true
    }
}
