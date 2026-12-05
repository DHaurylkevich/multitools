import SwiftUI

struct GrammarView: View {
    let check: (String) -> AsyncThrowingStream<String, Error>

    @State private var inputText = ""
    @State private var correctedText = ""
    @State private var request = StreamTaskController()

    private var hasResult: Bool {
        !correctedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PanelTokens.sectionSpacing) {
            TextInputSection(
                text: $inputText,
                placeholder: "Enter text to check...",
                isLoading: request.isRunning,
                submitHelp: "Check grammar (Enter)",
                onCancel: { request.cancel() },
                onSubmit: { checkGrammar() }
            )

            if hasResult {
                OutputSection(title: "Corrected", text: correctedText)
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

    private func checkGrammar() {
        let sourceText = inputText

        request.run {
            var hasStarted = false
            for try await chunk in check(sourceText) {
                if !hasStarted {
                    correctedText = ""
                    hasStarted = true
                }
                correctedText += chunk
            }

            if !hasStarted {
                correctedText = ""
            }
        }
    }
}
