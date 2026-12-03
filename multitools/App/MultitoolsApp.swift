import SwiftUI

@main
struct MultitoolsApp: App {
    private let radialController: RadialController
    private let hotKeyService: HotKeyService

    init() {
        let aiProvider = OllamaProvider()
        let aiService = AIService(aiProvider: aiProvider)

        let router = MenuActionRouter(
            aiService: aiService,
            windows: WindowCoordinator(),
            alerts: ModalAlertPresenter(),
            screenshotReader: ScreenshotTextReader(
                screen: ScreenService(),
                ocr: AppleVisionOCR()
            )
        )
        let radialController = RadialController(router: router)

        let hotKeyService = HotKeyService {
            Task { await aiProvider.preload() }

            Task { @MainActor in
                radialController.toggle()
            }
        }

        self.radialController = radialController
        self.hotKeyService = hotKeyService
    }

    var body: some Scene {
        MenuBarExtra("multitools", systemImage: "circle.grid.2x2") {
            SettingsView()
        }
        .menuBarExtraStyle(.window)
    }
}
