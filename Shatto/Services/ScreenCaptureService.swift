import AppKit

enum ScreenCaptureError: Error {
    case cancelled
    case processFailed(Int32)
    case imageLoadFailed
}

final class ScreenCaptureService {
    func capture() async throws -> CaptureResult {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("shatto-\(UUID().uuidString)")
            .appendingPathExtension("png")

        try await runScreencapture(outputURL: fileURL)

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            // No file means the user pressed esc to cancel the selection.
            throw ScreenCaptureError.cancelled
        }

        guard let image = NSImage(contentsOf: fileURL) else {
            throw ScreenCaptureError.imageLoadFailed
        }

        return CaptureResult(image: image, fileURL: fileURL, capturedAt: Date())
    }

    private func runScreencapture(outputURL: URL) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = ["-i", outputURL.path]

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
