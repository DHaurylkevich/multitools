import SwiftUI

enum ProviderConnectionState: Equatable {
    case idle
    case checking
    case connected([String])
    case failed(String)
}

struct AISettingsView: View {
    private let aiSettings: AISettings
    private let provider: any AIProviding

    @State private var providerKind: AIProviderKind
    @State private var baseURL: String
    @State private var model: String
    @State private var contextSize: Int
    @State private var maxTokens: Int
    @State private var temperature: Double
    @State private var keepAlive: AISettings.KeepAlive
    @State private var defaultLanguage: TranslationLanguage

    @State private var apiBaseURL: String
    @State private var apiModel: String
    @State private var apiKey: String

    @State private var connectionState: ProviderConnectionState = .idle
    @State private var memoryActionStatus: String?

    init(aiSettings: AISettings, provider: any AIProviding) {
        self.aiSettings = aiSettings
        self.provider = provider

        let kind = aiSettings.selectedProvider
        self._providerKind = State(initialValue: kind)
        self._baseURL = State(initialValue: aiSettings.baseURL)
        self._model = State(initialValue: aiSettings.model)
        self._contextSize = State(initialValue: aiSettings.contextSize)
        self._maxTokens = State(initialValue: aiSettings.maxTokens)
        self._temperature = State(initialValue: aiSettings.temperature)
        self._keepAlive = State(initialValue: aiSettings.keepAlive)
        self._defaultLanguage = State(initialValue: aiSettings.defaultTranslationLanguage)

        self._apiBaseURL = State(initialValue: aiSettings.apiBaseURL(for: kind))
        self._apiModel = State(initialValue: aiSettings.apiModel(for: kind))
        self._apiKey = State(initialValue: aiSettings.apiKey(for: kind))
    }

    var body: some View {
        Form {
            Section("Provider") {
                Picker("AI provider", selection: $providerKind) {
                    ForEach(AIProviderKind.allCases) { kind in
                        VStack(alignment: .leading, spacing: 2) {
                            Label(kind.title, systemImage: kind.icon)
                            Text(kind.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(kind)
                    }
                }
                .pickerStyle(.radioGroup)
                .onChange(of: providerKind) {
                    aiSettings.selectedProvider = providerKind
                    memoryActionStatus = nil
                    loadAPIState(for: providerKind)
                    connectionState = .idle
                    Task { await refreshConnection() }
                }

                Text("The selected provider is used for the next request, including already open tools.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if providerKind == .ollama {
                OllamaSettingsSection(
                    baseURL: $baseURL,
                    model: $model,
                    contextSize: $contextSize,
                    keepAlive: $keepAlive,
                    connectionState: connectionState,
                    memoryActionStatus: memoryActionStatus,
                    onBaseURLChange: { aiSettings.baseURL = $0 },
                    onModelChange: { aiSettings.model = $0 },
                    onContextSizeChange: { aiSettings.contextSize = $0 },
                    onKeepAliveChange: { aiSettings.keepAlive = $0 },
                    onRefresh: { Task { await refreshConnection() } },
                    onWarmUp: { Task { await warmUpModel() } },
                    onUnload: { Task { await unloadModel() } }
                )
            } else {
                APIProviderSettingsSection(
                    providerKind: providerKind,
                    apiBaseURL: $apiBaseURL,
                    apiModel: $apiModel,
                    apiKey: $apiKey,
                    connectionState: connectionState,
                    onBaseURLChange: { aiSettings.setAPIBaseURL($0, for: providerKind) },
                    onModelChange: { aiSettings.setAPIModel($0, for: providerKind) },
                    onAPIKeyChange: { aiSettings.setAPIKey($0, for: providerKind) },
                    onTestConnection: { Task { await refreshConnection() } }
                )
            }

            Section("Generation & defaults") {
                Stepper(
                    "Max response length: \(maxTokens) tokens",
                    value: $maxTokens,
                    in: AISettings.maxTokensRange,
                    step: 64
                )
                .onChange(of: maxTokens) {
                    aiSettings.maxTokens = maxTokens
                }

                HStack {
                    Text("Temperature: \(temperature.formatted(.number.precision(.fractionLength(1))))")
                    Slider(value: $temperature, in: AISettings.temperatureRange, step: 0.1)
                }
                .onChange(of: temperature) {
                    aiSettings.temperature = temperature
                }

                Picker("Default translate language", selection: $defaultLanguage) {
                    ForEach(TranslationLanguage.allCases) { lang in
                        Text(lang.title).tag(lang)
                    }
                }
                .onChange(of: defaultLanguage) {
                    aiSettings.defaultTranslationLanguage = defaultLanguage
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Reset AI Defaults") {
                        resetAIDefaults()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .task {
            await refreshConnection()
        }
    }

    private func loadAPIState(for kind: AIProviderKind) {
        apiBaseURL = aiSettings.apiBaseURL(for: kind)
        apiModel = aiSettings.apiModel(for: kind)
        apiKey = aiSettings.apiKey(for: kind)
    }

    private func refreshConnection() async {
        connectionState = .checking
        do {
            let models = try await provider.fetchAvailableModels()
            connectionState = .connected(models)
        } catch {
            switch providerKind {
            case .ollama:
                connectionState = .failed("Ollama unreachable")
            case .openAI, .claude, .gemini:
                connectionState = .failed(error.localizedDescription)
            }
        }
    }

    private func warmUpModel() async {
        memoryActionStatus = "Loading…"
        await provider.preload()
        memoryActionStatus = "Model warmed up"
    }

    private func unloadModel() async {
        memoryActionStatus = "Unloading…"
        await provider.unload()
        memoryActionStatus = "Unloaded"
    }

    private func resetAIDefaults() {
        aiSettings.resetDefaults()
        baseURL = aiSettings.baseURL
        model = aiSettings.model
        contextSize = aiSettings.contextSize
        maxTokens = aiSettings.maxTokens
        temperature = aiSettings.temperature
        keepAlive = aiSettings.keepAlive
        providerKind = aiSettings.selectedProvider
        defaultLanguage = aiSettings.defaultTranslationLanguage
        loadAPIState(for: providerKind)
        memoryActionStatus = nil
        Task { await refreshConnection() }
    }
}

struct ConnectionStatusBadge: View {
    let checkingLabel: String
    let state: ProviderConnectionState

    var body: some View {
        switch state {
        case .idle, .checking:
            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)
                Text(checkingLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .connected(let models):
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                Text("Connected • \(models.count) model\(models.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .failed(let message):
            HStack(spacing: 6) {
                Circle()
                    .fill(.red)
                    .frame(width: 8, height: 8)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(1)
            }
        }
    }
}
