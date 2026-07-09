import AppKit
import SwiftUI
import KeyboardShortcuts

@MainActor
final class PreferencesWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var eventMonitor: Any?
    private let shortcutSettings = ShortcutSettingsModel()
    private let previewSettings = PreviewSettingsStore.shared

    func show() {
        // The app runs as an accessory (LSUIElement, no Dock icon), and accessory
        // apps can't reliably become the key window / steal keyboard focus.
        // Switching to .regular while this window is open fixes that; we switch
        // back to .accessory on close so the Dock icon doesn't linger.
        NSApp.setActivationPolicy(.regular)

        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 380, height: 480),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Shatto Preferences"
            window.contentView = NSHostingView(
                rootView: PreferencesView(
                    shortcutSettings: shortcutSettings,
                    previewSettings: previewSettings,
                    onStartRecording: { [weak self] mode in self?.startRecording(mode) },
                    onChooseSaveDirectory: { [weak self] in self?.chooseSaveDirectory() }
                )
            )
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }

        refreshAllDisplays()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func refreshAllDisplays() {
        // Defensive: any prior recording should already have been cancelled by
        // windowWillClose, but make sure a stale in-progress state can't leak
        // into a freshly reopened window.
        shortcutSettings.recordingMode = nil
        for mode in CaptureMode.allCases {
            shortcutSettings.setText(describe(mode), for: mode)
        }
    }

    private func describe(_ mode: CaptureMode) -> String {
        KeyboardShortcuts.getShortcut(for: mode.shortcutName).map { $0.description } ?? "Not set"
    }

    // Called when the user clicks a shortcut row. Starts (or switches)
    // recording for that one row; the keydown monitor is installed only while
    // a recording is actually in progress, not for the whole time the
    // window is open.
    private func startRecording(_ mode: CaptureMode) {
        // If another row was mid-recording, revert its placeholder back to
        // its real shortcut before arming the new one — otherwise it's left
        // stuck showing "Press any key combination…" forever.
        if let previous = shortcutSettings.recordingMode, previous != mode {
            shortcutSettings.setText(describe(previous), for: previous)
        }

        shortcutSettings.recordingMode = mode
        shortcutSettings.setText("Press any key combination…", for: mode)
        startCapturing()
    }

    private func cancelRecording() {
        guard let mode = shortcutSettings.recordingMode else { return }
        shortcutSettings.recordingMode = nil
        shortcutSettings.setText(describe(mode), for: mode)
        stopCapturing()
    }

    // A hand-rolled capture instead of KeyboardShortcuts.Recorder: a local event
    // monitor fires for any keyDown reaching this app while the window is key,
    // regardless of which specific subview has first-responder status —
    // sidesteps the Recorder's own click-to-focus mechanism, which wasn't
    // engaging reliably. Only installed while a specific row is recording.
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
        guard let mode = shortcutSettings.recordingMode else { return }

        if event.keyCode == 53 { // esc — cancel just this row's recording, not the window
            cancelRecording()
            return
        }

        let key = KeyboardShortcuts.Key(rawValue: Int(event.keyCode))
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !modifiers.isEmpty else {
            shortcutSettings.setText("Needs at least one modifier key (⌘⌥⌃⇧)", for: mode)
            return
        }

        let shortcut = KeyboardShortcuts.Shortcut(key, modifiers: modifiers)
        KeyboardShortcuts.setShortcut(shortcut, for: mode.shortcutName)
        shortcutSettings.setText(shortcut.description, for: mode)
        shortcutSettings.recordingMode = nil
        stopCapturing()
    }

    private func chooseSaveDirectory() {
        guard let window else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.directoryURL = previewSettings.saveDirectory
        panel.message = "Choose a folder to save captures to"
        panel.prompt = "Choose"

        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.previewSettings.saveDirectory = url
        }
    }

    func windowWillClose(_ notification: Notification) {
        cancelRecording()
        stopCapturing()
        NSApp.setActivationPolicy(.accessory)
    }
}

@MainActor
private final class ShortcutSettingsModel: ObservableObject {
    @Published var fullScreenText = ""
    @Published var regionText = ""
    @Published var windowText = ""
    @Published var recordingMode: CaptureMode?

    func text(for mode: CaptureMode) -> String {
        switch mode {
        case .fullScreen: return fullScreenText
        case .region: return regionText
        case .window: return windowText
        }
    }

    func setText(_ text: String, for mode: CaptureMode) {
        switch mode {
        case .fullScreen: fullScreenText = text
        case .region: regionText = text
        case .window: windowText = text
        }
    }
}

private struct PreferencesView: View {
    @ObservedObject var shortcutSettings: ShortcutSettingsModel
    @ObservedObject var previewSettings: PreviewSettingsStore
    let onStartRecording: (CaptureMode) -> Void
    let onChooseSaveDirectory: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Capture Shortcuts")
                .font(.headline)

            VStack(spacing: 10) {
                ShortcutRow(
                    label: CaptureMode.fullScreen.shortLabel,
                    text: shortcutSettings.text(for: .fullScreen),
                    isRecording: shortcutSettings.recordingMode == .fullScreen,
                    onClick: { onStartRecording(.fullScreen) }
                )
                ShortcutRow(
                    label: CaptureMode.region.shortLabel,
                    text: shortcutSettings.text(for: .region),
                    isRecording: shortcutSettings.recordingMode == .region,
                    onClick: { onStartRecording(.region) }
                )
                ShortcutRow(
                    label: CaptureMode.window.shortLabel,
                    text: shortcutSettings.text(for: .window),
                    isRecording: shortcutSettings.recordingMode == .window,
                    onClick: { onStartRecording(.window) }
                )
            }

            Text("Click a shortcut, then press a key combination to set it. Esc cancels.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Text("Preview Duration")
                .font(.headline)
            Picker("", selection: $previewSettings.dismissDuration) {
                ForEach(PreviewDismissDuration.allCases) { duration in
                    Text(duration.label).tag(duration)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Text("How long the capture preview stays on screen. Choose Never to keep it until you close it.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Text("Save Location")
                .font(.headline)
            HStack {
                Text(NSString(string: previewSettings.saveDirectory.path).abbreviatingWithTildeInPath)
                    .font(.system(.body, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(nsColor: .textBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                Button("Choose…", action: onChooseSaveDirectory)
            }
            Text("Where captures are saved automatically when the preview times out, or when you click Save.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 380)
    }
}

private struct ShortcutRow: View {
    let label: String
    let text: String
    let isRecording: Bool
    let onClick: () -> Void

    var body: some View {
        HStack {
            Text(label)
                .frame(width: 90, alignment: .leading)

            Button(action: onClick) {
                Text(isRecording ? "Press any key combination…" : text)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(isRecording ? Color.secondary : Color.primary)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(nsColor: .textBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isRecording ? Color.accentColor : Color.clear, lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
        }
    }
}
