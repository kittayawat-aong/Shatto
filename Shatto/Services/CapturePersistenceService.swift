import Foundation

struct CapturePersistenceService {
    func save(_ result: CaptureResult, to directory: URL) throws -> URL {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let destination = uniqueDestinationURL(for: result.capturedAt, in: directory)
        try FileManager.default.copyItem(at: result.fileURL, to: destination)
        return destination
    }

    func discardTempFile(_ result: CaptureResult) {
        try? FileManager.default.removeItem(at: result.fileURL)
    }

    private func uniqueDestinationURL(for date: Date, in directory: URL) -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let base = "Shatto \(formatter.string(from: date))"

        var candidate = directory.appendingPathComponent(base).appendingPathExtension("png")
        var suffix = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(base) (\(suffix))").appendingPathExtension("png")
            suffix += 1
        }
        return candidate
    }
}
