import Foundation

struct OllamaConfig: Sendable {
    var requestTimeout: TimeInterval
    var preloadTimeout: TimeInterval
    var tagsTimeout: TimeInterval

    init(
        requestTimeout: TimeInterval = 60,
        preloadTimeout: TimeInterval = 15,
        tagsTimeout: TimeInterval = 4
    ) {
        self.requestTimeout = requestTimeout
        self.preloadTimeout = preloadTimeout
        self.tagsTimeout = tagsTimeout
    }

    func chatURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/api/chat")
    }

    func preloadURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/api/generate")
    }

    func tagsURL(baseURL: String) throws -> URL {
        try endpointURL(baseURL: baseURL, path: "/api/tags")
    }

    private func endpointURL(baseURL: String, path: String) throws -> URL {
        guard let url = URL(string: baseURL + path),
              let scheme = url.scheme,
              scheme == "http" || scheme == "https" else {
            throw OllamaError.invalidURL
        }
        return url
    }
}
