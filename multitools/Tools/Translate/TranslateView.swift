import SwiftUI

struct TranslateView: View {
    let translate: (String, TranslationLanguage) -> AsyncThrowingStream<String, Error>

    @State private var inputText: String
    @State private var result = ""
    @State private var selectedLanguage: TranslationLanguage
    @State private var request = StreamTaskController()

    init(
        translate: @escaping (String, TranslationLanguage) -> AsyncThrowingStream<String, Error>,
        initialText: String = "",
        initialLanguage: TranslationLanguage = .default
    ) {
        self.translate = translate
        self._inputText = State(initialValue: initialText)
        self._selectedLanguage = State(initialValue: initialLanguage)
    }

    private var hasResult: Bool {
        !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PanelTokens.sectionSpacing) {
            LanguageBar(language: $selectedLanguage)
                .onChange(of: selectedLanguage) {
                    guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    translateText(debounce: .milliseconds(200))
                }

            TextInputSection(
                text: $inputText,
                placeholder: "Enter text to translate...",
                isLoading: request.isRunning,
                submitHelp: "Translate (Enter)",
                onCancel: { request.cancel() },
                onSubmit: { translateText() }
            )

            if hasResult {
                OutputSection(title: "Translation", text: result)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let errorMessage = request.errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, PanelTokens.contentPadding)
        .padding(.top, PanelTokens.topPadding)
        .padding(.bottom, PanelTokens.contentPadding)
        .frame(minWidth: PanelTokens.minWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(WindowBackdrop().ignoresSafeArea())
        .animation(FeedbackTokens.resultAnimation, value: hasResult)
        .animation(FeedbackTokens.resultAnimation, value: request.errorMessage)
        .onDisappear {
            request.cancel()
        }
    }

    private func translateText(debounce: Duration = .zero) {
        let sourceText = inputText
        let targetLanguage = selectedLanguage

        request.run(debounce: debounce) {
            var hasStarted = false
            for try await chunk in translate(sourceText, targetLanguage) {
                if !hasStarted {
                    result = ""
                    hasStarted = true
                }
                result += chunk
            }

            if !hasStarted {
                result = ""
            }
        }
    }
}
