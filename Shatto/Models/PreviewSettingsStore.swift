import Foundation

enum PreviewDismissDuration: Double, CaseIterable, Identifiable {
    case twoSeconds = 2
    case threeSeconds = 3
    case fiveSeconds = 5
    case tenSeconds = 10
    case never = 0

    var id: Double { rawValue }

    var label: String {
        self == .never ? "Never" : "\(Int(rawValue))s"
    }
}

@MainActor
final class PreviewSettingsStore: ObservableObject {
    static let shared = PreviewSettingsStore()

    private static let durationKey = "previewDismissDuration"
    private static let saveDirectoryKey = "previewSaveDirectoryPath"

    @Published var dismissDuration: PreviewDismissDuration {
        didSet {
            UserDefaults.standard.set(dismissDuration.rawValue, forKey: Self.durationKey)
        }
    }

    @Published var saveDirectory: URL {
        didSet {
            UserDefaults.standard.set(saveDirectory.path, forKey: Self.saveDirectoryKey)
        }
    }

    private init() {
        let stored = UserDefaults.standard.object(forKey: Self.durationKey) as? Double
        dismissDuration = stored.flatMap(PreviewDismissDuration.init(rawValue:)) ?? .fiveSeconds

        let storedPath = UserDefaults.standard.string(forKey: Self.saveDirectoryKey)
        saveDirectory = storedPath.map { URL(fileURLWithPath: $0, isDirectory: true) }
            ?? FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop", isDirectory: true)
    }
}
