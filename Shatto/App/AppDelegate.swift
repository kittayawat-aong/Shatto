import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = CaptureViewModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        HotkeyManager.register { [viewModel] in
            viewModel.capture()
        }
    }
}
