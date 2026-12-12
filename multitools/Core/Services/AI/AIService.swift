import Foundation

struct AIService {
    private let aiProvider: any AIProviding

    init(aiProvider: any AIProviding) {
        self.aiProvider = aiProvider
    }

    func translate(_ text: String, to language: TranslationLanguage) -> AsyncThrowingStream<String, Error> {
        stream(
            systemPrompt: """
            You are a precise, professional translation engine.
            Your sole purpose is to translate the user text into \(language.rawValue).

            RULES:
            1. Output ONLY the direct translation.
            2. Do not include any explanations, greetings, comments, or quotes.
            3. Maintain the original formatting, line breaks, and punctuation as closely as possible.
            4. If the source text is already in \(language.rawValue), return it as is.
            """,
            userText: text
        )
    }

    func explain(_ text: String) -> AsyncThrowingStream<String, Error> {
        stream(
            systemPrompt: """
            You are an expert AI assistant.
            Explain concepts clearly, concisely, and accurately.
            Adapt the depth of explanation to the query.
            Use bullet points and concrete examples when helpful.
            Respond in the exact same language as the user's input.
            """,
            userText: text
        )
    }

    func checkGrammar(_ text: String) -> AsyncThrowingStream<String, Error> {
        stream(
            systemPrompt: """
            You are an expert grammar, spelling, and style correction engine.
            Analyze the user text, fix any grammatical, spelling, or stylistic errors.
            Return ONLY the fully corrected text without explanations or introductory notes.
            """,
            userText: text
        )
    }

    private func stream(systemPrompt: String, userText: String) -> AsyncThrowingStream<String, Error> {
        let trimmed = userText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return AsyncThrowingStream { $0.finish(throwing: AIServiceError.emptyText) }
        }

        return aiProvider.stream(systemPrompt: systemPrompt, userPrompt: trimmed)
    }
}

enum AIServiceError: LocalizedError {
    case emptyText

    var errorDescription: String? {
        switch self {
        case .emptyText:
            return "Введите текст для обработки."
        }
    }
}
