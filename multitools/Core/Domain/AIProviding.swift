import Foundation

protocol AIProviding: Sendable {
    func stream(
        systemPrompt: String,
        userPrompt: String
    ) -> AsyncThrowingStream<String, Error>

    func preload() async
    func unload() async
    func fetchAvailableModels() async throws -> [String]
}

extension AIProviding {
    func preload() async {}
    func unload() async {}
    func fetchAvailableModels() async throws -> [String] { [] }
}
