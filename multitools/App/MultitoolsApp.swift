import SwiftUI

@main
struct MultitoolsApp: App {
    private let aiSettings: AISettings
    private let menuSettings: MenuSettings
    private let aiProvider: AIProviding
    private let radialController: RadialController
    private let hotKeyService: HotKeyService

    init() {
        let aiSettings = AISettings()
        let menuSettings = MenuSettings()
        let aiProvider = AIProviderFactory.makeProvider(
            kind: aiSettings.default,
            settings: aiSettings
        )
        let aiService = AIService(aiProvider: aiProvider)

        let router = MenuActionRouter(
            aiService: aiService,
            aiSettings: aiSettings,
            windows: WindowCoordinator(),
            alerts: ModalAlertPresenter(),
            screenshotReader: ScreenshotTextReader(
                screen: ScreenService(),
                ocr: AppleVisionOCR()
            )
        )
        let radialController = RadialController(
            menuSettings: menuSettings,
            onSelectAction: router.open
        )

        let hotKeyService = HotKeyService {
            Task { @MainActor in
                guard radialController.toggle() else { return }
                Task { await aiProvider.preload() }
            }
        }

        self.aiSettings = aiSettings
        self.menuSettings = menuSettings
        self.aiProvider = aiProvider
        self.radialController = radialController
        self.hotKeyService = hotKeyService
    }

    var body: some Scene {
        MenuBarExtra("multitools", systemImage: "circle.grid.2x2") {
            SettingsView(
                aiSettings: aiSettings,
                menuSettings: menuSettings,
                hotKeyService: hotKeyService,
                ollamaProvider: aiProvider,
                onOpenRadialMenu: {
                    radialController.show()
                }
            )
        }
        .menuBarExtraStyle(.window)
    }
}
