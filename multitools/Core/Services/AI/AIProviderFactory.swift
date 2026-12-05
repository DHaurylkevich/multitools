enum AIProviderKind: String, CaseIterable, Identifiable, Sendable {
    case ollama
    case api

    var id: String { rawValue }
    
    var title: String {
            switch self {
            case .ollama: return "Ollama (Local)"
            case .api: return "External API"
            }
        }

    var subtitle: String {
        switch self {
        case .ollama: return "Run models locally on this Mac"
        case .api: return "Connect to a remote AI API"
        }
    }

    var icon: String {
        switch self {
        case .ollama: return "desktopcomputer"
        case .api: return "cloud"
        }
    }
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

struct SwitchingAIProvider: AIProviding {
    private let settings: AISettings

    init(settings: AISettings) {
        self.settings = settings
    }

    func stream(
        systemPrompt: String,
        userPrompt: String
    ) -> AsyncThrowingStream<String, Error> {
        current.stream(systemPrompt: systemPrompt, userPrompt: userPrompt)
    }

    func preload() async {
        await current.preload()
    }

    func unload() async {
        await current.unload()
    }

    func fetchAvailableModels() async throws -> [String] {
        try await current.fetchAvailableModels()
    }

    private var current: any AIProviding {
        AIProviderFactory.makeProvider(
            kind: settings.selectedProvider,
            settings: settings
        )
    }
}
