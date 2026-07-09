import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = CaptureViewModel()
    let statusBarController = StatusBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBarController.install { [viewModel] mode in
            viewModel.capture(mode: mode)
        }
        HotkeyManager.register { [viewModel] mode in
            viewModel.capture(mode: mode)
        }
    }
}
