enum AIProviderKind: String, CaseIterable, Identifiable, Sendable {
    case ollama
    case openAI
    case claude
    case gemini

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ollama: return "Ollama (Local)"
        case .openAI: return "OpenAI (GPT)"
        case .claude: return "Anthropic (Claude)"
        case .gemini: return "Google (Gemini)"
        }
    }

    var subtitle: String {
        switch self {
        case .ollama: return "Run models locally on this Mac"
        case .openAI: return "OpenAI API with your own key"
        case .claude: return "Anthropic Messages API with your own key"
        case .gemini: return "Google Gemini API with your own key"
        }
    }

    var icon: String {
        switch self {
        case .ollama: return "desktopcomputer"
        case .openAI, .claude, .gemini: return "cloud"
        }
    }
}

enum AIProviderFactory {
    static func makeProvider(kind: AIProviderKind, settings: AISettings) -> any AIProviding {
        switch kind {
        case .ollama:
            return OllamaProvider(settings: settings)
        case .openAI:
            return APIProvider(format: .openAI, settings: settings)
        case .claude:
            return APIProvider(format: .anthropic, settings: settings)
        case .gemini:
            return APIProvider(format: .gemini, settings: settings)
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
