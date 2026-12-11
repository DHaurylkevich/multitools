import Foundation

enum APIFormat: String, Sendable {
    case openAI
    case anthropic
    case gemini

    var providerKind: AIProviderKind {
        switch self {
        case .openAI: return .openAI
        case .anthropic: return .claude
        case .gemini: return .gemini
        }
    }
}

actor APIProvider: AIProviding {
    private let format: APIFormat
    private let configuration: APIConfig
    private let settings: AISettings
    private let session: URLSession

    init(
        format: APIFormat,
        configuration: APIConfig = APIConfig(),
        settings: AISettings = AISettings(),
        session: URLSession = .shared
    ) {
        self.format = format
        self.configuration = configuration
        self.settings = settings
        self.session = session
    }

    func fetchAvailableModels() async throws -> [String] {
        let request = try makeModelsRequest()
        let (data, response) = try await session.data(for: request)
        try Self.validate(response, data: data)

        do {
            switch format {
            case .openAI, .anthropic:
                let decoded = try JSONDecoder().decode(ModelListResponse.self, from: data)
                return Array(Set(decoded.data.map(\.id))).sorted()
            case .gemini:
                let decoded = try JSONDecoder().decode(GeminiModelListResponse.self, from: data)
                let names = decoded.models
                    .filter { $0.supportedGenerationMethods?.contains("generateContent") ?? true }
                    .map(\.name)
                    .map { $0.hasPrefix("models/") ? String($0.dropFirst("models/".count)) : $0 }
                return Array(Set(names)).sorted()
            }
        } catch {
            throw APIError.decodingFailed(error.localizedDescription)
        }
    }

    nonisolated func stream(
        systemPrompt: String,
        userPrompt: String
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let request = try makeChatRequest(
                        systemPrompt: systemPrompt,
                        userPrompt: userPrompt
                    )
                    let (bytes, response) = try await session.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw APIError.invalidResponse
                    }

                    guard (200..<300).contains(httpResponse.statusCode) else {
                        var body = Data()
                        for try await byte in bytes {
                            body.append(byte)
                        }
                        throw APIError.serverError(
                            httpResponse.statusCode,
                            Self.serverMessage(from: body)
                        )
                    }

                    for try await line in bytes.lines {
                        try Task.checkCancellation()

                        guard line.hasPrefix("data:") else { continue }
                        let payload = String(line.dropFirst("data:".count))
                            .trimmingCharacters(in: .whitespaces)
                        guard !payload.isEmpty, payload != "[DONE]" else { continue }
                        guard let data = payload.data(using: .utf8) else { continue }

                        if let text = try Self.extractText(
                            from: data,
                            format: format
                        ), !text.isEmpty {
                            continuation.yield(text)
                        }
                    }

                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch let error as URLError where error.code == .cancelled {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    private nonisolated func makeChatRequest(
        systemPrompt: String,
        userPrompt: String
    ) throws -> URLRequest {
        var request = URLRequest(url: try chatURL())
        request.httpMethod = "POST"
        request.timeoutInterval = configuration.requestTimeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        applyAuthorization(to: &request, key: try requireAPIKey())

        let model = settings.apiModel(for: format.providerKind)
        let encoder = JSONEncoder()

        switch format {
        case .openAI:
            request.httpBody = try encoder.encode(
                OpenAIChatRequest(
                    model: model,
                    messages: [
                        OpenAIChatRequest.Message(role: "system", content: systemPrompt),
                        OpenAIChatRequest.Message(role: "user", content: userPrompt)
                    ],
                    stream: true,
                    temperature: settings.temperature,
                    maxTokens: settings.maxTokens
                )
            )
        case .anthropic:
            request.httpBody = try encoder.encode(
                AnthropicChatRequest(
                    model: model,
                    maxTokens: settings.maxTokens,
                    temperature: settings.temperature,
                    system: systemPrompt,
                    messages: [AnthropicChatRequest.Message(role: "user", content: userPrompt)],
                    stream: true
                )
            )
        case .gemini:
            request.httpBody = try encoder.encode(
                GeminiChatRequest(
                    systemInstruction: GeminiChatRequest.Content(parts: [.init(text: systemPrompt)]),
                    contents: [
                        GeminiChatRequest.Content(role: "user", parts: [.init(text: userPrompt)])
                    ],
                    generationConfig: GeminiChatRequest.GenerationConfig(
                        temperature: settings.temperature,
                        maxOutputTokens: settings.maxTokens
                    )
                )
            )
        }

        return request
    }

    private nonisolated func chatURL() throws -> URL {
        let baseURL = settings.apiBaseURL(for: format.providerKind)

        switch format {
        case .openAI:
            return try configuration.chatCompletionsURL(baseURL: baseURL)
        case .anthropic:
            return try configuration.messagesURL(baseURL: baseURL)
        case .gemini:
            return try configuration.geminiStreamURL(
                baseURL: baseURL,
                model: settings.apiModel(for: format.providerKind)
            )
        }
    }

    private nonisolated func makeModelsRequest() throws -> URLRequest {
        var request = URLRequest(url: try configuration.modelsURL(
            baseURL: settings.apiBaseURL(for: format.providerKind)
        ))
        request.httpMethod = "GET"
        request.timeoutInterval = configuration.modelsTimeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        applyAuthorization(to: &request, key: try requireAPIKey())
        return request
    }

    private nonisolated func applyAuthorization(to request: inout URLRequest, key: String) {
        switch format {
        case .openAI:
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        case .anthropic:
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        case .gemini:
            request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        }
    }

    private nonisolated func requireAPIKey() throws -> String {
        let key = settings.apiKey(for: format.providerKind)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { throw APIError.missingAPIKey }
        return key
    }

    private static func validate(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw APIError.serverError(httpResponse.statusCode, serverMessage(from: data))
        }
    }

    private static func serverMessage(from data: Data) -> String? {
        if let decoded = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
            return decoded.error.message
        }
        let text = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (text?.isEmpty == false) ? text : nil
    }

    private static func extractText(from data: Data, format: APIFormat) throws -> String? {
        let decoder = JSONDecoder()

        switch format {
        case .openAI:
            return try decoder.decode(OpenAIChunk.self, from: data)
                .choices.first?.delta?.content
        case .anthropic:
            return try decoder.decode(AnthropicChunk.self, from: data).delta?.text
        case .gemini:
            let chunk = try decoder.decode(GeminiChunk.self, from: data)
            return chunk.candidates?.first?.content?.parts?
                .filter { $0.thought != true }
                .compactMap(\.text)
                .joined()
        }
    }
}

private struct OpenAIChatRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }

    let model: String
    let messages: [Message]
    let stream: Bool
    let temperature: Double
    let maxTokens: Int

    enum CodingKeys: String, CodingKey {
        case model, messages, stream, temperature
        case maxTokens = "max_tokens"
    }
}

private struct AnthropicChatRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }

    let model: String
    let maxTokens: Int
    let temperature: Double
    let system: String
    let messages: [Message]
    let stream: Bool

    enum CodingKeys: String, CodingKey {
        case model, temperature, system, messages, stream
        case maxTokens = "max_tokens"
    }
}

private struct GeminiChatRequest: Encodable {
    struct Part: Encodable {
        let text: String
    }

    struct Content: Encodable {
        var role: String?
        let parts: [Part]
    }

    struct GenerationConfig: Encodable {
        let temperature: Double
        let maxOutputTokens: Int
    }

    let systemInstruction: Content
    let contents: [Content]
    let generationConfig: GenerationConfig

    enum CodingKeys: String, CodingKey {
        case contents
        case systemInstruction = "system_instruction"
        case generationConfig = "generation_config"
    }
}

private struct OpenAIChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable {
            let content: String?
        }

        let delta: Delta?
    }

    let choices: [Choice]
}

private struct AnthropicChunk: Decodable {
    struct Delta: Decodable {
        let text: String?
    }

    let delta: Delta?
}

private struct GeminiChunk: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                let text: String?
                let thought: Bool?
            }

            let parts: [Part]?
        }

        let content: Content?
    }

    let candidates: [Candidate]?
}

private struct ModelListResponse: Decodable {
    struct Model: Decodable {
        let id: String
    }

    let data: [Model]
}

private struct GeminiModelListResponse: Decodable {
    struct Model: Decodable {
        let name: String
        let supportedGenerationMethods: [String]?
    }

    let models: [Model]
}

private struct ErrorResponse: Decodable {
    struct APIErrorBody: Decodable {
        let message: String
    }

    let error: APIErrorBody
}
