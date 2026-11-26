//
//  APIClient.swift
//  Evently
//
//  Created by BitFuse on 25/11/2026.
//

import Foundation

/// One request to the Evently API.
struct APIRequest {
    var method: String
    var path: String
    var query: [URLQueryItem] = []
    var body: Data?
    var contentType: String?
    /// false for login / register / refresh / logout: no token, and a 401
    /// there must never trigger a refresh (it would loop).
    var isAuthenticated = true
    /// Extra headers, e.g. `Idempotency-Key` on a booking (Phase 9A).
    var headers: [String: String] = [:]

    static func get(_ path: String, query: [URLQueryItem] = []) -> APIRequest {
        APIRequest(method: "GET", path: path, query: query)
    }

    static func json(_ method: String, _ path: String, _ body: some Encodable, isAuthenticated: Bool = true) throws -> APIRequest {
        APIRequest(
            method: method,
            path: path,
            body: try JSONEncoder().encode(body),
            contentType: "application/json",
            isAuthenticated: isAuthenticated
        )
    }

    static func delete(_ path: String) -> APIRequest {
        APIRequest(method: "DELETE", path: path)
    }
}

/// `URLSession` + the API's rules, in one place (Phase 9A):
///
/// 1. adds `Authorization: Bearer <access token>`;
/// 2. on **401**, refreshes the tokens ONCE and repeats the request;
/// 3. turns every failure into an `AppError` the screens can show:
///
///    | What happened                         | AppError                       |
///    |---------------------------------------|--------------------------------|
///    | no connection / server down           | `.network`                     |
///    | 4xx / 5xx                             | `.server(message:code:...)`    |
///    | refresh token refused (login is over) | `.sessionExpired` + logged out |
///    | JSON that doesn't match a DTO         | `.decoding`                    |
///
/// The Android app splits this into an OkHttp interceptor (1), an
/// Authenticator (2) and `apiCall { }` (3).
final class APIClient {
    let baseURL: URL
    private let session: URLSession
    private let authSession: AuthSession

    /// THE REFRESH RACE: the dashboard may send 3 requests at once and get
    /// three 401s. If each refreshed, the 2nd and 3rd would send a refresh
    /// token the 1st already rotated away, and the server treats that as
    /// theft and revokes the whole login. So the first 401 starts ONE refresh
    /// task; the others await the same task. (On Android: `synchronized`.)
    /// This class runs on the main actor, so checking and setting this
    /// property can't interleave.
    private var refreshTask: Task<AuthTokens, Error>?

    init(baseURL: URL = APIConfiguration.baseURL, session: URLSession = .shared, authSession: AuthSession) {
        self.baseURL = baseURL
        self.session = session
        self.authSession = authSession
    }

    // MARK: - Public

    func send<Response: Decodable>(_ request: APIRequest, as type: Response.Type = Response.self) async throws -> Response {
        let data = try await data(for: request)
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw AppError.decoding
        }
    }

    /// For 204 No Content (DELETE, logout).
    func sendWithoutResponse(_ request: APIRequest) async throws {
        _ = try await data(for: request)
    }

    // MARK: - Status and refresh

    private func data(for request: APIRequest) async throws -> Data {
        let token = request.isAuthenticated ? authSession.tokens?.accessToken : nil
        var (data, response) = try await perform(request, accessToken: token)

        if response.statusCode == 401, request.isAuthenticated, let token {
            // Expired access token: refresh (once, shared) and try again ONCE.
            let fresh = try await refreshedTokens(replacing: token)
            (data, response) = try await perform(request, accessToken: fresh.accessToken)
        }

        guard (200..<300).contains(response.statusCode) else {
            let retryAfter = response.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            throw Self.error(from: data, statusCode: response.statusCode, retryAfterSeconds: retryAfter)
        }
        return data
    }

    /// Returns tokens newer than `failedAccessToken`, refreshing only if nobody else has.
    private func refreshedTokens(replacing failedAccessToken: String) async throws -> AuthTokens {
        // Another request already refreshed while ours was in flight: just use it.
        if let current = authSession.tokens, current.accessToken != failedAccessToken {
            return current
        }
        if let refreshTask {
            do {
                return try await refreshTask.value
            } catch AppError.server(_, _, let status) where status == 401 || status == 403 {
                throw AppError.sessionExpired // the first request already logged out
            }
        }
        guard let refreshToken = authSession.tokens?.refreshToken else {
            throw AppError.sessionExpired
        }

        let task = Task { try await self.callRefresh(refreshToken) }
        refreshTask = task
        defer { refreshTask = nil }
        do {
            let tokens = try await task.value
            authSession.update(tokens)
            return tokens
        } catch AppError.server(_, _, let status) where status == 401 || status == 403 {
            // Refresh token expired, revoked, or the account was disabled.
            authSession.signOut()
            throw AppError.sessionExpired
        }
        // Offline during the refresh: the error passes through and the user
        // stays logged in (the next request will try again).
    }

    private func callRefresh(_ refreshToken: String) async throws -> AuthTokens {
        let request = try APIRequest.json("POST", "auth/refresh", RefreshRequestDTO(refreshToken: refreshToken), isAuthenticated: false)
        let dto: TokenResponseDTO = try await send(request)
        return AuthTokens(accessToken: dto.accessToken, refreshToken: dto.refreshToken)
    }

    // MARK: - Transport

    private func perform(_ request: APIRequest, accessToken: String?) async throws -> (Data, HTTPURLResponse) {
        var components = URLComponents(url: baseURL.appending(path: request.path), resolvingAgainstBaseURL: false)!
        if !request.query.isEmpty { components.queryItems = request.query }
        var urlRequest = URLRequest(url: components.url!)
        urlRequest.httpMethod = request.method
        urlRequest.httpBody = request.body
        urlRequest.timeoutInterval = 15
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        if let contentType = request.contentType {
            urlRequest.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        if let accessToken {
            urlRequest.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }
        for (name, value) in request.headers {
            urlRequest.setValue(value, forHTTPHeaderField: name)
        }

        do {
            let (data, response) = try await session.data(for: urlRequest)
            guard let http = response as? HTTPURLResponse else { throw AppError.network }
            return (data, http)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError() // the screen went away: not an error to show
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as AppError {
            throw error
        } catch {
            throw AppError.network
        }
    }

    /// The API's error body, turned into one readable message.
    /// "Some fields are invalid." alone doesn't help in an alert, so the
    /// first field error is added: "Some fields are invalid. title: ...".
    ///
    /// A 429 (RATE_LIMITED, backend Phase 7) says how long to wait in the
    /// `Retry-After` header; the message tells the user (Android: the same).
    static func error(from data: Data, statusCode: Int, retryAfterSeconds: Int? = nil) -> AppError {
        guard let dto = try? JSONDecoder().decode(APIErrorDTO.self, from: data) else {
            return .server(message: "The server returned an error (HTTP \(statusCode)).", code: "HTTP_\(statusCode)", statusCode: statusCode)
        }
        var message = dto.detail
        if dto.code == "VALIDATION_ERROR", let first = dto.errors?.first {
            message += " \(first.field ?? "request"): \(first.message)"
        } else if let retryAfterSeconds {
            message += " (Try again in \(retryAfterSeconds) s.)"
        }
        return .server(message: message, code: dto.code, statusCode: statusCode)
    }
}

extension APIRequest {
    /// `application/x-www-form-urlencoded`, for POST /auth/login (the OAuth2
    /// password flow: the email goes in a field called "username").
    static func form(_ path: String, _ fields: [String: String]) -> APIRequest {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let body = fields
            .sorted { $0.key < $1.key }
            .map { key, value in
                "\(key)=\(value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value)"
            }
            .joined(separator: "&")
        return APIRequest(
            method: "POST",
            path: path,
            body: Data(body.utf8),
            contentType: "application/x-www-form-urlencoded",
            isAuthenticated: false
        )
    }
}
