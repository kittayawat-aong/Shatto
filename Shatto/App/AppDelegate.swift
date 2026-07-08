import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = CaptureViewModel()
    let statusBarController = StatusBarController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBarController.install()
        HotkeyManager.register { [viewModel] in
            viewModel.capture()
        }
    }
}
