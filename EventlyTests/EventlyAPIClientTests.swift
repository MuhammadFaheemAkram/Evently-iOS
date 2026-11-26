//
//  EventlyAPIClientTests.swift
//  EventlyTests
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9A: `APIClient` + `EventlyAPI` against a fake server: what the
/// requests look like, how errors become `AppError`s, and the token refresh.
@MainActor
@Suite("API client")
struct EventlyAPIClientTests {
    private func makeAPI(
        _ server: StubServer,
        tokens: AuthTokens? = AuthTokens(accessToken: "access-1", refreshToken: "refresh-1")
    ) -> (EventlyAPI, AuthSession) {
        let session = AuthSession(store: InMemoryTokenStore(tokens))
        let client = APIClient(session: server.session, authSession: session)
        return (EventlyAPI(client: client), session)
    }

    // MARK: - Requests

    // Every call (public lists too) sends the token: with it the server
    // fills in the user's own isSaved / isRsvped flags.
    @Test("requests carry the bearer token and ask for JSON")
    func bearerToken() async throws {
        let server = RecordedEvently.server()
        let (api, _) = makeAPI(server)

        _ = try await api.events()

        let request = try #require(server.requests.first)
        #expect(request.path == "/api/v1/events")
        #expect(request.authorization == "Bearer access-1")
        #expect(request.header("Accept") == "application/json")
        #expect(request.query == "limit=50")
    }

    @Test("login is a FORM post with the email as 'username', and needs no token")
    func loginIsAForm() async throws {
        let server = StubServer { _, _, _ in .json(Fixture.tokens(access: "a", refresh: "r")) }
        let (api, _) = makeAPI(server, tokens: nil)

        let tokens = try await api.login(email: "attendee+1@evently.app", password: "p&ss word")

        #expect(tokens.accessToken == "a")
        #expect(tokens.refreshToken == "r")
        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.path == "/api/v1/auth/login")
        #expect(request.authorization == nil)
        #expect(request.header("Content-Type") == "application/x-www-form-urlencoded")
        // "+", "@", "&" and " " are percent-encoded, or the server would read
        // "+" as a space and "&" as the start of another field.
        #expect(request.bodyText == "password=p%26ss%20word&username=attendee%2B1%40evently.app")
    }

    // Ids go into the path lowercased (the server's UUID format).
    @Test("ids in paths are lowercased")
    func lowercasedIds() async throws {
        let server = RecordedEvently.server()
        let (api, _) = makeAPI(server)

        _ = try await api.event(id: Fixture.designSummitId.uppercased())

        #expect(server.requests.first?.path == "/api/v1/events/\(Fixture.designSummitId)")
    }

    // MARK: - Errors

    @Test("the server's own message is shown (recorded 401 from a wrong password)")
    func wrongPassword() async {
        let server = StubServer { _, _, _ in .json(Fixture.text("error_401_login"), status: 401) }
        let (api, session) = makeAPI(server, tokens: nil)

        await #expect(throws: AppError.server(message: "Incorrect email or password.", code: "UNAUTHORIZED", statusCode: 401)) {
            _ = try await api.login(email: "attendee@evently.app", password: "wrong-password")
        }
        // A 401 on login is a wrong password, never a reason to refresh.
        #expect(server.requests("POST", "auth/refresh").isEmpty)
        #expect(session.isLoggedIn == false)
    }

    @Test("a 404 keeps the server's sentence and status (recorded)")
    func notFound() async {
        let server = StubServer { _, _, _ in .json(Fixture.text("error_404_event"), status: 404) }
        let (api, _) = makeAPI(server)

        await #expect(throws: AppError.server(
            message: "Event 00000000-0000-0000-0000-000000000000 was not found.", code: "NOT_FOUND", statusCode: 404
        )) {
            _ = try await api.event(id: "00000000-0000-0000-0000-000000000000")
        }
    }

    // Backend Phase 7 rate limiting: the user should know how long to wait.
    @Test("a 429 tells the user how long to wait (Retry-After header)")
    func rateLimited() async throws {
        let server = StubServer { _, _, _ in
            .json(#"{"detail":"Too many requests.","code":"RATE_LIMITED"}"#, status: 429, headers: ["Retry-After": "30"])
        }
        let (api, _) = makeAPI(server)

        let error = await failure { _ = try await api.events() }

        let appError = try #require(error as? AppError)
        #expect(appError == .server(message: "Too many requests. (Try again in 30 s.)", code: "RATE_LIMITED", statusCode: 429))
        #expect(appError.errorDescription?.hasSuffix("(Try again in 30 s.)") == true)
    }

    @Test("a 422 shows its first field error")
    func validationError() async {
        let server = StubServer { _, _, _ in
            .json(#"{"detail":"Some fields are invalid.","code":"VALIDATION_ERROR","errors":[{"field":"fullName","location":"body","message":"String should have at least 1 character"}]}"#, status: 422)
        }
        let (api, _) = makeAPI(server)

        await #expect(throws: AppError.server(
            message: "Some fields are invalid. fullName: String should have at least 1 character", code: "VALIDATION_ERROR", statusCode: 422
        )) {
            _ = try await api.updateMe(UpdateMeRequestDTO(fullName: "", avatarUrl: nil))
        }
    }

    @Test("a non-JSON error page (a proxy's 502) still gives a readable message")
    func nonJSONError() async {
        let server = StubServer { _, _, _ in StubServer.Response(status: 502, body: Data("<html>Bad Gateway</html>".utf8)) }
        let (api, _) = makeAPI(server)

        await #expect(throws: AppError.server(message: "The server returned an error (HTTP 502).", code: "HTTP_502", statusCode: 502)) {
            _ = try await api.events()
        }
    }

    @Test("no connection is .network, not a server error")
    func offline() async {
        let (api, _) = makeAPI(TestSupport.offlineServer())

        await #expect(throws: AppError.network) {
            _ = try await api.events()
        }
    }

    @Test("JSON that doesn't match the DTO is .decoding")
    func decoding() async {
        let server = StubServer { _, _, _ in .json(#"{"unexpected":true}"#) }
        let (api, _) = makeAPI(server)

        await #expect(throws: AppError.decoding) {
            _ = try await api.events()
        }
    }

    // MARK: - Token refresh

    // THE REFRESH RACE: refresh tokens rotate, and sending an already-used
    // one makes the server revoke the whole login. Four 401s at once must
    // share ONE refresh.
    @Test("FOUR requests that get 401 at once share ONE refresh, then all succeed")
    func singleFlightRefresh() async throws {
        let server = StubServer { method, path, request in
            if path == "auth/refresh" {
                // Slow on purpose: the other three 401s arrive while it runs.
                return .json(Fixture.tokens(access: "access-2", refresh: "refresh-2"), delay: 0.2)
            }
            if request.value(forHTTPHeaderField: "Authorization") == "Bearer access-2" {
                return RecordedEvently.response(method, path, request)
            }
            return .json(#"{"detail":"Token expired.","code":"UNAUTHORIZED"}"#, status: 401)
        }
        let (api, session) = makeAPI(server)

        async let a = api.events()
        async let b = api.savedEvents()
        async let c = api.tickets(when: "upcoming")
        async let d = api.me()
        let (events, saved, tickets, me) = try await (a, b, c, d)

        #expect(events.items.count == 7)
        #expect(saved.items.isEmpty)
        #expect(tickets.count == 1)
        #expect(me.fullName == "Alex Morgan")
        #expect(server.requests("POST", "auth/refresh").count == 1)
        #expect(server.requests("POST", "auth/refresh").first?.bodyJSON["refresh_token"] as? String == "refresh-1")
        #expect(server.requests("POST", "auth/refresh").first?.authorization == nil)
        #expect(server.requests.filter { $0.authorization == "Bearer access-1" }.count == 4)
        #expect(server.requests.filter { $0.authorization == "Bearer access-2" }.count == 4)
        // The ROTATED refresh token is kept for next time.
        #expect(session.tokens == AuthTokens(accessToken: "access-2", refreshToken: "refresh-2"))
    }

    @Test("a refused refresh token logs out, and every waiting request says why")
    func refreshRefused() async throws {
        let server = StubServer { _, path, _ in
            if path == "auth/refresh" {
                return .json(#"{"detail":"Refresh token revoked.","code":"UNAUTHORIZED"}"#, status: 401, delay: 0.1)
            }
            return .json(#"{"detail":"Token expired.","code":"UNAUTHORIZED"}"#, status: 401)
        }
        let (api, session) = makeAPI(server)

        async let first = failure { _ = try await api.events() }
        async let second = failure { _ = try await api.me() }
        let errors = await [first, second]

        #expect(errors.map { $0 as? AppError } == [.sessionExpired, .sessionExpired])
        #expect(server.requests("POST", "auth/refresh").count == 1)
        #expect(session.isLoggedIn == false) // → the app shows the login screen
    }

    // Offline during the refresh is NOT a refused token: stay logged in.
    @Test("a refresh that fails for lack of connection keeps the user logged in")
    func refreshOffline() async {
        let server = StubServer { _, path, _ in
            path == "auth/refresh" ? .offline : .json(#"{"detail":"Token expired.","code":"UNAUTHORIZED"}"#, status: 401)
        }
        let (api, session) = makeAPI(server)

        await #expect(throws: AppError.network) {
            _ = try await api.events()
        }
        #expect(session.tokens == AuthTokens(accessToken: "access-1", refreshToken: "refresh-1"))
    }
}
