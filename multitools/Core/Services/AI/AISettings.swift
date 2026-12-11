import Foundation

struct AISettings: @unchecked Sendable {
    static let defaultBaseURL = "http://127.0.0.1:11434"
    static let defaultModel = "gemma4:e2b-it-qat"
    static let defaultContextSize = 1024
    static let defaultMaxTokens = 256
    static let defaultTemperature = 0.1
    static let defaultAiProvider = AIProviderKind.ollama

    static func defaultAPIBaseURL(for kind: AIProviderKind) -> String {
        switch kind {
        case .ollama: return defaultBaseURL
        case .openAI: return "https://api.openai.com/v1"
        case .claude: return "https://api.anthropic.com/v1"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        }
    }

    static func defaultAPIModel(for kind: AIProviderKind) -> String {
        switch kind {
        case .ollama: return defaultModel
        case .openAI: return "gpt-4o-mini"
        case .claude: return "claude-sonnet-4-20250514"
        case .gemini: return "gemini-2.0-flash"
        }
    }

    static let contextSizeRange = 512...8192
    static let maxTokensRange = 32...2048
    static let temperatureRange = 0.0...1.0

    enum KeepAlive: String, CaseIterable, Identifiable {
        case immediately = "0"
        case oneMinute = "1m"
        case fiveMinutes = "5m"
        case thirtyMinutes = "30m"
        case neverLoaded = "-1"

        static let defaultValue: KeepAlive = .oneMinute

        var id: Self { self }

        var title: String {
            switch self {
            case .immediately: return "Unload right after each request"
            case .oneMinute: return "Unload 1 minute after the last request"
            case .fiveMinutes: return "Unload 5 minutes after the last request"
            case .thirtyMinutes: return "Unload 30 minutes after the last request"
            case .neverLoaded: return "Keep loaded"
            }
        }
    }

    private enum Key {
        static let baseURL = "ai.baseURL"
        static let model = "ai.model"
        static let contextSize = "ai.contextSize"
        static let maxTokens = "ai.maxTokens"
        static let temperature = "ai.temperature"
        static let keepAlive = "ai.keepAlive"
        static let selectedProvider = "ai.selectedProvider"
        static let defaultTranslationLanguage = "ai.defaultTranslationLanguage"

        static func apiBaseURL(for kind: AIProviderKind) -> String {
            "ai.api.\(kind.rawValue).baseURL"
        }

        static func apiModel(for kind: AIProviderKind) -> String {
            "ai.api.\(kind.rawValue).model"
        }

        static func apiKeyAccount(for kind: AIProviderKind) -> String {
            "apiKey.\(kind.rawValue)"
        }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var baseURL: String {
        get {
            let stored = defaults.string(forKey: Key.baseURL)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return stored.isEmpty ? Self.defaultBaseURL : Self.normalizedBaseURL(stored)
        }
        nonmutating set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(Self.normalizedBaseURL(trimmed), forKey: Key.baseURL)
        }
    }

    var model: String {
        get {
            let stored = defaults.string(forKey: Key.model) ?? ""
            return stored.isEmpty ? Self.defaultModel : stored
        }
        nonmutating set {
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            defaults.set(trimmed, forKey: Key.model)
        }
    }

    var contextSize: Int {
        get {
            let stored = defaults.integer(forKey: Key.contextSize)
            return stored > 0 ? Self.clamp(stored, to: Self.contextSizeRange) : Self.defaultContextSize
        }
        nonmutating set {
            defaults.set(Self.clamp(newValue, to: Self.contextSizeRange), forKey: Key.contextSize)
        }
    }

    var maxTokens: Int {
        get {
            let stored = defaults.integer(forKey: Key.maxTokens)
            return stored > 0 ? Self.clamp(stored, to: Self.maxTokensRange) : Self.defaultMaxTokens
        }
        nonmutating set {
            defaults.set(Self.clamp(newValue, to: Self.maxTokensRange), forKey: Key.maxTokens)
        }
    }

    var temperature: Double {
        get {
            guard let stored = defaults.object(forKey: Key.temperature) as? Double else {
                return Self.defaultTemperature
            }
            return min(max(stored, Self.temperatureRange.lowerBound), Self.temperatureRange.upperBound)
        }
        nonmutating set {
            let clamped = min(max(newValue, Self.temperatureRange.lowerBound), Self.temperatureRange.upperBound)
            defaults.set(clamped, forKey: Key.temperature)
        }
    }

    var keepAlive: KeepAlive {
        get {
            defaults.string(forKey: Key.keepAlive).flatMap(KeepAlive.init(rawValue:)) ?? .defaultValue
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Key.keepAlive)
        }
    }

    var defaultTranslationLanguage: TranslationLanguage {
        get {
            defaults.string(forKey: Key.defaultTranslationLanguage)
                .flatMap(TranslationLanguage.init(rawValue:)) ?? .default
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Key.defaultTranslationLanguage)
        }
    }

    func resetDefaults() {
        baseURL = Self.defaultBaseURL
        model = Self.defaultModel
        contextSize = Self.defaultContextSize
        maxTokens = Self.defaultMaxTokens
        temperature = Self.defaultTemperature
        keepAlive = .defaultValue
        selectedProvider = Self.defaultAiProvider
        defaultTranslationLanguage = .default
    }
    
    var selectedProvider: AIProviderKind {
        get {
            let stored = defaults.string(forKey: Key.selectedProvider)
            // Ранее удалённый провайдер сохранял значение "api".
            if stored == "api" { return .openAI }
            return stored.flatMap(AIProviderKind.init(rawValue:)) ?? Self.defaultAiProvider
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Key.selectedProvider)
        }
    }

    func apiBaseURL(for kind: AIProviderKind) -> String {
        let stored = defaults.string(forKey: Key.apiBaseURL(for: kind))?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return stored.isEmpty ? Self.defaultAPIBaseURL(for: kind) : Self.normalizedBaseURL(stored)
    }

    func setAPIBaseURL(_ value: String, for kind: AIProviderKind) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(Self.normalizedBaseURL(trimmed), forKey: Key.apiBaseURL(for: kind))
    }

    func apiModel(for kind: AIProviderKind) -> String {
        let stored = defaults.string(forKey: Key.apiModel(for: kind)) ?? ""
        return stored.isEmpty ? Self.defaultAPIModel(for: kind) : stored
    }

    func setAPIModel(_ value: String, for kind: AIProviderKind) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(trimmed, forKey: Key.apiModel(for: kind))
    }

    func apiKey(for kind: AIProviderKind) -> String {
        APIKeyStore.read(account: Key.apiKeyAccount(for: kind))
    }

    func setAPIKey(_ value: String, for kind: AIProviderKind) {
        APIKeyStore.write(value, account: Key.apiKeyAccount(for: kind))
    }

    private static func normalizedBaseURL(_ raw: String) -> String {
        guard !raw.isEmpty else { return "" }
        return raw.hasSuffix("/") ? String(raw.dropLast()) : raw
    }

    private static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
