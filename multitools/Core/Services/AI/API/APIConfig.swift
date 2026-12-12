import Foundation

struct APIConfig: Sendable {
    var requestTimeout: TimeInterval
    var modelsTimeout: TimeInterval

    init(
        requestTimeout: TimeInterval = 120,
        modelsTimeout: TimeInterval = 15
    ) {
        self.requestTimeout = requestTimeout
        self.modelsTimeout = modelsTimeout
    }

    func chatCompletionsURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/chat/completions")
    }

    func messagesURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/messages")
    }

    func modelsURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/models")
    }

    func geminiStreamURL(baseURL: String, model: String) throws -> URL {
        let name = model.hasPrefix("models/") ? String(model.dropFirst("models/".count)) : model
        guard var components = URLComponents(string: baseURL + "/models/\(name):streamGenerateContent") else {
            throw APIError.invalidURL
        }
        guard let scheme = components.scheme, scheme == "http" || scheme == "https" else {
            throw APIError.invalidURL
        }
        components.queryItems = [URLQueryItem(name: "alt", value: "sse")]
        guard let url = components.url else {
            throw APIError.invalidURL
        }
        return url
    }

    private func endpointURL(baseURL: String, path: String) throws -> URL {
        guard let url = URL(string: baseURL + path),
              let scheme = url.scheme,
              scheme == "http" || scheme == "https" else {
            throw APIError.invalidURL
        }
        return url
    }
}

enum APIError: LocalizedError {
    case invalidURL
    case missingAPIKey
    case invalidResponse
    case serverError(Int, String?)
    case decodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Некорректный адрес API. Проверьте базовый URL в настройках провайдера."
        case .missingAPIKey:
            return "Не задан API-ключ. Добавьте его в Settings → AI → выбранный провайдер."
        case .invalidResponse:
            return "Неверный ответ от API-провайдера."
        case .serverError(let code, let message):
            if let message, !message.isEmpty {
                return "API вернул ошибку \(code): \(message)"
            }
            return "API вернул ошибку \(code)."
        case .decodingFailed(let details):
            return "Не удалось разобрать ответ API: \(details)"
        }
    }
}
