import Foundation
import Observation
import Security

enum GeminiPrompt {
    static func canSend(_ question: String) -> Bool {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 1_000 else { return false }
        let localTerms = #"(?i)\b(my|mine|me|i am|i have|i weigh|i was diagnosed|today|yesterday|logged?|measurements?|workout log|apple health|medical|diagnos\w*|injur\w*|pain\w*|symptom\w*|medicat\w*|surgery|pregnan\w*|faint\w*|starv\w*|purge\w*|diabet\w*|therapy|disease|allerg\w*|prescri\w*|email|phone|address)\b|@|\d{3,}"#
        return trimmed.range(of: localTerms, options: .regularExpression) == nil
    }
}

enum GeminiError: LocalizedError, Equatable {
    case malformedKey, invalidKey, keychain, keyRestricted, projectAccess, billing, modelUnavailable, credentialType
    case offline, timeout, quota, unavailable, rejected, noAnswer

    var errorDescription: String? {
        switch self {
        case .malformedKey: "Paste only the API key from Google AI Studio. The key can’t contain spaces or line breaks."
        case .invalidKey: "Google reported that this Gemini API key is invalid or expired. Copy the key again from Google AI Studio."
        case .credentialType: "Google couldn’t use this credential for generation. Check the key type and project access in Google AI Studio."
        case .keychain: "Fit Cult couldn’t access its API key. Try again with the iPhone unlocked."
        case .keyRestricted: "Google blocked this API key because of its restrictions. Check that your key allows the Gemini API and requests from Fit Cult."
        case .projectAccess: "Google denied this project access to Gemini. Check project access and account verification in Google AI Studio."
        case .billing: "Google reported a billing or eligibility requirement for this Gemini project. Check its status in Google AI Studio."
        case .modelUnavailable: "This Gemini model isn’t available to your project. Check Gemini 3.5 Flash-Lite access in Google AI Studio."
        case .offline: "Couldn’t reach Gemini. Check your internet connection and try again."
        case .timeout: "The Gemini request timed out. Try again in a moment."
        case .quota: "This Gemini project reached its rate or usage limit. Check the project’s limits in Google AI Studio or try again later."
        case .unavailable: "Gemini is temporarily unavailable. The local coach can still reply."
        case .rejected: "Gemini couldn’t process this request."
        case .noAnswer: "Gemini didn’t return a usable reply."
        }
    }
}

struct GeminiClient {
    private static let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent")!
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForRequest = 18
        configuration.timeoutIntervalForResource = 24
        return URLSession(configuration: configuration)
    }()

    private struct RequestBody: Encodable {
        let systemInstruction: Content
        let contents: [Content]
        let generationConfig: GenerationConfig
    }

    private struct GenerationConfig: Encodable {
        let maxOutputTokens: Int
        let temperature: Double
    }

    private struct Content: Codable {
        let parts: [Part]
    }

    private struct Part: Codable {
        let text: String?
        var thought: Bool? = nil
    }

    private struct Response: Decodable {
        struct Candidate: Decodable {
            let content: Content?
            let finishReason: String?
        }
        let candidates: [Candidate]?
    }

    static func normalizedKey(_ input: String) throws -> String {
        let key = input.trimmingCharacters(in: .whitespacesAndNewlines)
        // Treat credentials as opaque, including the punctuation and length of AI Studio auth keys.
        guard !key.isEmpty, key.utf8.count <= 8_192,
              key.utf8.allSatisfy({ (33...126).contains($0) })
        else { throw GeminiError.malformedKey }
        return key
    }

    static func request(question: String, key: String, maxOutputTokens: Int = 768) throws -> URLRequest {
        guard GeminiPrompt.canSend(question) else { throw GeminiError.rejected }
        var request = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 18)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(try normalizedKey(key), forHTTPHeaderField: "x-goog-api-key")
        let system = """
        You are Fit Cult's general exercise coach. Give concise, practical information about
        general fitness, movement technique and training habits. Use plain text and short paragraphs.
        Never diagnose, assess an injury, prescribe a diet, recommend extreme calorie targets, or
        claim fat can be lost from a particular body area by training it. Do not ask for personal
        or health data. Redirect medical questions to an appropriate health professional.
        """
        let body = RequestBody(systemInstruction: Content(parts: [Part(text: system)]),
                               contents: [Content(parts: [Part(text: question)])],
                               generationConfig: GenerationConfig(maxOutputTokens: maxOutputTokens, temperature: 0.4))
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }

    static func verify(key: String) async throws {
        let request = try request(question: "Reply OK.", key: key, maxOutputTokens: 32)
        let (data, status) = try await send(request)
        try checkResponse(data, status: status)
        // A successful generation can exhaust the short output budget before returning visible text.
        guard (try? JSONDecoder().decode(Response.self, from: data).candidates?.isEmpty) == false
        else { throw GeminiError.noAnswer }
    }

    static func reply(to question: String, key: String) async throws -> String {
        let (data, status) = try await send(request(question: question, key: key))
        return try decodeAnswer(data, status: status)
    }

    private static func send(_ request: URLRequest) async throws -> (Data, Int) {
        do {
            let (data, response) = try await session.data(for: request, delegate: NoRedirect())
            guard let response = response as? HTTPURLResponse else { throw GeminiError.unavailable }
            return (data, response.statusCode)
        } catch let error as URLError {
            switch error.code {
            case .cancelled: throw CancellationError()
            case .timedOut: throw GeminiError.timeout
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
                 .cannotConnectToHost, .dnsLookupFailed: throw GeminiError.offline
            default: throw GeminiError.unavailable
            }
        }
    }

    private struct APIError: Decodable {
        struct Status: Decodable {
            struct Detail: Decodable {
                let reason: String?
            }
            let status: String?
            let details: [Detail]?
        }
        let error: Status
    }

    static func checkResponse(_ data: Data, status: Int) throws {
        guard !(200...299).contains(status) else { return }
        let error = (try? JSONDecoder().decode(APIError.self, from: data))?.error
        let reasons = Set(error?.details?.compactMap(\.reason) ?? [])
        if !reasons.isDisjoint(with: ["API_KEY_INVALID", "API_KEY_EXPIRED", "API_KEY_NOT_FOUND"]) {
            throw GeminiError.invalidKey
        }
        if reasons.contains("ACCESS_TOKEN_TYPE_UNSUPPORTED") {
            throw GeminiError.credentialType
        }
        if reasons.contains(where: { $0.hasPrefix("API_KEY_") }) {
            throw GeminiError.keyRestricted
        }
        if !reasons.isDisjoint(with: ["BILLING_DISABLED", "BILLING_NOT_ENABLED", "BILLING_REQUIRED"]) {
            throw GeminiError.billing
        }
        if !reasons.isDisjoint(with: ["SERVICE_DISABLED", "CONSUMER_INVALID", "USER_PROJECT_DENIED", "ACCESS_TOKEN_SCOPE_INSUFFICIENT"]) {
            throw GeminiError.projectAccess
        }
        switch (status, error?.status) {
        case (401, _): throw GeminiError.invalidKey
        case (402, _), (400, "FAILED_PRECONDITION"): throw GeminiError.billing
        case (403, _): throw GeminiError.projectAccess
        case (404, _): throw GeminiError.modelUnavailable
        case (429, _): throw GeminiError.quota
        case (500...599, _): throw GeminiError.unavailable
        default: throw GeminiError.rejected
        }
    }

    static func decodeAnswer(_ data: Data, status: Int) throws -> String {
        try checkResponse(data, status: status)
        guard let candidate = try JSONDecoder().decode(Response.self, from: data).candidates?.first,
              let parts = candidate.content?.parts,
              candidate.finishReason == nil || ["STOP", "MAX_TOKENS"].contains(candidate.finishReason ?? "")
        else { throw GeminiError.noAnswer }
        let text = parts.filter { $0.thought != true }.compactMap(\.text).joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw GeminiError.noAnswer }
        return String(text.prefix(3_000))
    }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}

@Observable @MainActor
final class GeminiSettings {
    private let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: (Bundle.main.bundleIdentifier ?? "FitCult") + ".coach",
        kSecAttrAccount as String: "gemini-key"
    ]

    private(set) var isConfigured = false

    init() { refresh() }

    func refresh() { isConfigured = (try? readKey()) != nil }

    func connect(_ input: String) async throws {
        let key = try GeminiClient.normalizedKey(input)
        try await GeminiClient.verify(key: key)
        try Task.checkCancellation()
        try saveKey(key)
    }

    func testConnection() async throws {
        try await GeminiClient.verify(key: readKey())
    }

    private func saveKey(_ key: String) throws {
        let data = Data(key.utf8)
        var item = query
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        item[kSecValueData as String] = data
        let status = SecItemAdd(item as CFDictionary, nil)
        if status == errSecDuplicateItem {
            let updated = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
            guard updated == errSecSuccess else { throw GeminiError.keychain }
        } else if status != errSecSuccess {
            throw GeminiError.keychain
        }
        isConfigured = true
    }

    func removeKey() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw GeminiError.keychain }
        isConfigured = false
    }

    func reply(to question: String) async throws -> String {
        try await GeminiClient.reply(to: question, key: readKey())
    }

    private func readKey() throws -> String {
        var fields = query
        fields[kSecReturnData as String] = true
        fields[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(fields as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, let key = String(data: data, encoding: .utf8)
        else { throw GeminiError.keychain }
        return key
    }
}
