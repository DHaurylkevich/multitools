import Foundation

protocol AIProviding: Sendable {
    func stream(
        systemPrompt: String,
        userPrompt: String
    ) -> AsyncThrowingStream<String, Error>
}
