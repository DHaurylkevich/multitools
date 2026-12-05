import Foundation

actor OllamaProvider: AIProviding {
    private let configuration: OllamaConfig
    private let settings: AISettings
    private let session: URLSession

    private var preloadTask: Task<Void, Never>?

    init(
        configuration: OllamaConfig = OllamaConfig(),
        settings: AISettings = AISettings(),
        session: URLSession = .shared
    ) {
        self.configuration = configuration
        self.settings = settings
        self.session = session
    }

    /// Загружает модель в память заранее: объединяет параллельные вызовы в один запрос.
    func preload() async {
        guard settings.keepAlive != .immediately else { return }

        if let preloadTask {
            await preloadTask.value
            return
        }

        let task = Task {
            _ = try? await sendLifecycleRequest(keepAlive: settings.keepAlive.rawValue)
        }

        self.preloadTask = task
        await task.value
        self.preloadTask = nil
    }

    /// Немедленно выгружает текущую модель из RAM на сервере Ollama.
    func unload() async {
        preloadTask?.cancel()
        preloadTask = nil
        try? await sendLifecycleRequest(keepAlive: "0")
    }

    func fetchAvailableModels() async throws -> [String] {
        let url = try configuration.tagsURL(baseURL: settings.baseURL)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = configuration.tagsTimeout

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OllamaError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw OllamaError.serverError(httpResponse.statusCode)
        }

        let decoded = try JSONDecoder().decode(TagsResponse.self, from: data)
        return Array(Set(decoded.models.map(\.name))).sorted()
    }

    nonisolated func stream(systemPrompt: String, userPrompt: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let url = try configuration.chatURL(baseURL: settings.baseURL)
                    let body = ChatRequest(
                        model: settings.model,
                        messages: [
                            ChatMessage(role: "system", content: systemPrompt),
                            ChatMessage(role: "user", content: userPrompt)
                        ],
                        stream: true,
                        think: false,
                        keepAlive: settings.keepAlive.rawValue,
                        options: currentOptions()
                    )
                    let request = try makeRequest(
                        to: url,
                        timeout: configuration.requestTimeout,
                        body: body
                    )

                    let (bytes, response) = try await session.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw OllamaError.invalidResponse
                    }

                    guard (200..<300).contains(httpResponse.statusCode) else {
                        throw OllamaError.serverError(httpResponse.statusCode)
                    }

                    let decoder = JSONDecoder()
                    for try await line in bytes.lines {
                        try Task.checkCancellation()
                        guard !line.isEmpty, let data = line.data(using: .utf8) else { continue }

                        let chunk = try decoder.decode(ChatStreamResponse.self, from: data)
                        if !chunk.message.content.isEmpty {
                            continuation.yield(chunk.message.content)
                        }
                        if chunk.done {
                            break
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

    private func sendLifecycleRequest(keepAlive: String) async throws {
        let url = try configuration.preloadURL(baseURL: settings.baseURL)
        let body = PreloadRequest(
            model: settings.model,
            keepAlive: keepAlive,
            // Ollama перезагружает модель, если num_ctx в запросе отличается от загруженного,
            // поэтому прогрев обязан совпадать с реальным запросом.
            options: currentOptions()
        )
        let request = try makeRequest(
            to: url,
            timeout: configuration.preloadTimeout,
            body: body
        )
        let (_, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw OllamaError.invalidResponse
        }
    }

    nonisolated private func makeRequest<Body: Encodable>(
        to url: URL,
        timeout: TimeInterval,
        body: Body
    ) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = timeout
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    nonisolated private func currentOptions() -> ChatOptions {
        ChatOptions(
            numCtx: settings.contextSize,
            numPredict: settings.maxTokens,
            temperature: settings.temperature
        )
    }
}

private struct PreloadRequest: Encodable {
    let model: String
    let stream: Bool = false
    let keepAlive: String
    let options: ChatOptions

    enum CodingKeys: String, CodingKey {
        case model, stream, options
        case keepAlive = "keep_alive"
    }
}

private struct ChatRequest: Encodable {
    let model: String
    let messages: [ChatMessage]
    let stream: Bool
    let think: Bool
    let keepAlive: String
    let options: ChatOptions

    enum CodingKeys: String, CodingKey {
        case model, messages, stream, think, options
        case keepAlive = "keep_alive"
    }
}

private struct ChatOptions: Encodable {
    let numCtx: Int
    let numPredict: Int
    let temperature: Double

    enum CodingKeys: String, CodingKey {
        case temperature
        case numCtx = "num_ctx"
        case numPredict = "num_predict"
    }
}

private struct ChatMessage: Codable {
    let role: String
    let content: String
}

private struct ChatStreamResponse: Decodable {
    let message: ChatMessage
    let done: Bool
}

private struct TagsResponse: Decodable {
    struct Model: Decodable {
        let name: String
    }

    let models: [Model]
}

enum OllamaError: LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Некорректный URL сервера Ollama."
        case .invalidResponse:
            return "Неверный ответ от локального сервера Ollama."
        case .serverError(let code):
            return "Ошибка Ollama сервера с кодом \(code). Убедитесь, что модель загружена."
        }
    }
}
