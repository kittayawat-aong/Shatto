import Foundation

@MainActor
final class CaptureViewModel: ObservableObject {
    @Published var latestCapture: CaptureResult?

    private let captureService: ScreenCaptureService
    private let panelController: PreviewPanelController

    init(
        captureService: ScreenCaptureService? = nil,
        panelController: PreviewPanelController? = nil
    ) {
        self.captureService = captureService ?? ScreenCaptureService()
        self.panelController = panelController ?? PreviewPanelController()
    }

    func capture(mode: CaptureMode) {
        Task {
            guard let result = try? await captureService.capture(mode: mode) else { return }
            latestCapture = result
            panelController.show(result)
        }
    }
}
