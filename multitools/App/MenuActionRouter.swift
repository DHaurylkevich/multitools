import SwiftUI

@MainActor
final class MenuActionRouter {
    private let aiService: AIService
    private let aiSettings: AISettings
    private let windows: WindowCoordinator
    private let alerts: ModalAlertPresenter
    private let screenshotReader: ScreenshotTextReader

    init(
        aiService: AIService,
        aiSettings: AISettings = AISettings(),
        windows: WindowCoordinator,
        alerts: ModalAlertPresenter,
        screenshotReader: ScreenshotTextReader
    ) {
        self.aiService = aiService
        self.aiSettings = aiSettings
        self.windows = windows
        self.alerts = alerts
        self.screenshotReader = screenshotReader
    }

    func open(_ action: AppAction) {
        switch action {
        case .translateText:
            present(
                .translateText,
                content: TranslateView(
                    translate: aiService.translate,
                    initialLanguage: aiSettings.defaultTranslationLanguage
                )
            )
        case .askAI:
            present(.askAI, content: AskAIView(explain: aiService.explain))
        case .grammar:
            present(.grammar, content: GrammarView(check: aiService.checkGrammar))
        case .translateScreenshot:
            openRecognizedScreenshotText()
        }
    }

    private func present<Content: View>(
        _ action: AppAction,
        replaceExistingContent: Bool = false,
        content: Content
    ) {
        windows.present(
            ToolWindow(
                id: action.id,
                title: action.windowTitle,
                size: ToolWindowTokens.defaultSize,
                replaceExistingContent: replaceExistingContent
            ),
            content: AnyView(content)
        )
    }

    private func openRecognizedScreenshotText() {
        Task { [weak self] in
            guard let self else { return }
            do {
                let text = try await screenshotReader.readTextFromScreenshot()
                present(
                    .translateText,
                    replaceExistingContent: true,
                    content: TranslateView(
                        translate: aiService.translate,
                        initialText: text,
                        initialLanguage: aiSettings.defaultTranslationLanguage
                    )
                )
            } catch ScreenshotTextError.cancelled {
            } catch {
                alerts.present(title: "Снимок экрана", message: error.localizedDescription)
            }
        }
    }
}
