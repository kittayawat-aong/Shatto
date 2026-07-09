import AppKit
import CoreGraphics

enum ScreenCaptureError: Error {
    case cancelled
    case processFailed(Int32)
    case imageLoadFailed
}

/// The three independent capture flows the app supports, each with its own
/// global shortcut (see HotkeyManager) and its own `screencapture` invocation.
enum CaptureMode: CaseIterable, Hashable {
    case fullScreen
    case region
    case window

    /// `screencapture` arguments for this mode, excluding the output path.
    fileprivate var screencaptureArguments: [String] {
        switch self {
        case .fullScreen:
            // Capture whichever display currently has the mouse cursor, not
            // always the system's "main" display — otherwise working on a
            // secondary monitor silently captures the wrong screen.
            return Self.currentScreenArguments()
        case .region:
            // -i: interactive; space toggles region/window selection within
            // the one interactive session — unchanged from today's behavior.
            return ["-i"]
        case .window:
            // -i -w: interactive, but -w locks selection to window mode so
            // space can't toggle it back to region mode mid-session.
            return ["-i", "-w"]
        }
    }

    /// Maps the display under the mouse cursor to a `screencapture -D`
    /// index (1 = main, 2 = secondary, ...). Falls back to `-m` (main
    /// display only) if the cursor's screen can't be resolved for any
    /// reason (e.g. a single-display Mac, where it's equivalent anyway).
    private static func currentScreenArguments() -> [String] {
        let mouseLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouseLocation) }),
              let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return ["-m"]
        }

        let targetDisplayID = CGDirectDisplayID(screenNumber.uint32Value)

        var displayCount: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &displayCount)
        var displayIDs = [CGDirectDisplayID](repeating: 0, count: Int(displayCount))
        CGGetActiveDisplayList(displayCount, &displayIDs, &displayCount)

        guard let index = displayIDs.firstIndex(of: targetDisplayID) else {
            return ["-m"]
        }

        return ["-D", "\(index + 1)"]
    }

    /// Menu item title, e.g. "Capture Full Screen".
    var menuTitle: String {
        "Capture \(shortLabel)"
    }

    /// Short label used for the Preferences shortcut rows, e.g. "Full Screen".
    var shortLabel: String {
        switch self {
        case .fullScreen: return "Full Screen"
        case .region: return "Region"
        case .window: return "Window"
        }
    }
}

final class ScreenCaptureService {
    func capture(mode: CaptureMode) async throws -> CaptureResult {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("shatto-\(UUID().uuidString)")
            .appendingPathExtension("png")

        try await runScreencapture(mode: mode, outputURL: fileURL)

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            // No file means the user pressed esc to cancel the selection.
            throw ScreenCaptureError.cancelled
        }

        guard let image = NSImage(contentsOf: fileURL) else {
            throw ScreenCaptureError.imageLoadFailed
        }

        return CaptureResult(image: image, fileURL: fileURL, capturedAt: Date())
    }

    private func runScreencapture(mode: CaptureMode, outputURL: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = mode.screencaptureArguments + [outputURL.path]

            process.terminationHandler = { process in
                if process.terminationStatus == 0 {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: ScreenCaptureError.processFailed(process.terminationStatus))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
