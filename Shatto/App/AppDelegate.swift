import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = CaptureViewModel()
    let statusBarController = StatusBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBarController.install { [viewModel] in
            viewModel.capture()
        }
        HotkeyManager.register { [viewModel] in
            viewModel.capture()
        }
    }
}
