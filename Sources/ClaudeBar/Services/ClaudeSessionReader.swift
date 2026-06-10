import Foundation
import Security

/// Reads the existing Claude session (Claude Code OAuth credentials) from the
/// macOS Keychain — no re-authentication required — and fetches usage from
/// Claude's internal OAuth usage endpoint.
struct ClaudeSessionReader: Sendable {

    enum SessionError: LocalizedError {
        case noSession
        case unauthorized
        case badResponse(Int)

        var errorDescription: String? {
            switch self {
            case .noSession:
                return "Unable to read Claude session"
            case .unauthorized:
                return "Claude session expired — run Claude Code once to refresh it"
            case .badResponse(let code):
                return "Claude returned an unexpected response (\(code))"
            }
        }
    }

    private struct StoredCredentials: Decodable {
        struct OAuth: Decodable {
            let accessToken: String
            let expiresAt: Double?
            let subscriptionType: String?
        }
        let claudeAiOauth: OAuth
    }

    private static let keychainService = "Claude Code-credentials"
    private static let usageURL = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config)
    }()

    // MARK: Credentials

    private func loadAccessToken() throws -> String {
        let data: Data
        if let keychainData = readKeychain() {
            data = keychainData
        } else if let fileData = readCredentialsFile() {
            data = fileData
        } else {
            throw SessionError.noSession
        }
        guard let credentials = try? JSONDecoder().decode(StoredCredentials.self, from: data) else {
            throw SessionError.noSession
        }
        return credentials.claudeAiOauth.accessToken
    }

    private func readKeychain() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess else { return nil }
        return item as? Data
    }

    private func readCredentialsFile() -> Data? {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".claude/.credentials.json")
        return try? Data(contentsOf: url)
    }

    // MARK: Usage

    func fetchUsage() async throws -> UsageResponse {
        let token = try loadAccessToken()
        var request = URLRequest(url: Self.usageURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let (data, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw SessionError.badResponse(0)
        }
        switch http.statusCode {
        case 200:
            return try APIDecoding.makeDecoder().decode(UsageResponse.self, from: data)
        case 401, 403:
            throw SessionError.unauthorized
        default:
            throw SessionError.badResponse(http.statusCode)
        }
    }
}
