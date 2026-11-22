import Foundation

struct APIConfig {
    static var baseURL: URL = URL(string: "https://lex-one.online")! // adjust if needed
    static var accessTokenProvider: () -> String? = { nil } // inject real session later
}

enum APIError: Error { case invalidURL, http(Int), decoding, missingToken }

final class APIClient {
    static let shared = APIClient()
    private init() {}

    private func request(_ path: String, query: [URLQueryItem] = [], method: String = "GET", body: Data? = nil, contentType: String? = nil, requiresAuth: Bool = true) async throws -> (Data, HTTPURLResponse) {
        guard var components = URLComponents(url: APIConfig.baseURL, resolvingAgainstBaseURL: false) else { throw APIError.invalidURL }
        components.path = "/web/api/v1" + path
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw APIError.invalidURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        if let body = body { req.httpBody = body }
        if let ct = contentType { req.setValue(ct, forHTTPHeaderField: "Content-Type") }
        if requiresAuth {
            guard let token = APIConfig.accessTokenProvider() else { throw APIError.missingToken }
            // Raw token, no 'Bearer ' prefix
            req.setValue(token, forHTTPHeaderField: "Authorization")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.decoding }
        guard 200..<300 ~= http.statusCode else { throw APIError.http(http.statusCode) }
        return (data, http)
    }

    func getJSON<T: Decodable>(_ path: String, query: [URLQueryItem] = [], requiresAuth: Bool = true) async throws -> T {
        let (data, _) = try await request(path, query: query, requiresAuth: requiresAuth)
        do { return try JSONDecoder().decode(T.self, from: data) } catch { throw APIError.decoding }
    }

    func postForm<T: Decodable>(_ path: String, form: [String: String], requiresAuth: Bool = true) async throws -> T {
        let body = form.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }.joined(separator: "&").data(using: .utf8)
        let (data, _) = try await request(path, method: "POST", body: body, contentType: "application/x-www-form-urlencoded", requiresAuth: requiresAuth)
        do { return try JSONDecoder().decode(T.self, from: data) } catch { throw APIError.decoding }
    }

    func putJSON<T: Decodable, U: Encodable>(_ path: String, bodyObject: U, requiresAuth: Bool = true) async throws -> T {
        let body = try JSONEncoder().encode(bodyObject)
        let (data, _) = try await request(path, method: "PUT", body: body, contentType: "application/json", requiresAuth: requiresAuth)
        do { return try JSONDecoder().decode(T.self, from: data) } catch { throw APIError.decoding }
    }
}
