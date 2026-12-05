enum AIProviderKind: String, CaseIterable, Identifiable, Sendable {
    case ollama
    case api

    var id: String { rawValue }
}

enum AIProviderFactory {
    static func makeProvider(kind: AIProviderKind, settings: AISettings) -> any AIProviding {
        switch kind {
        case .ollama:
            return OllamaProvider(settings: settings)
        case .api:
            return OllamaProvider(settings: settings)
        }
    }
}
