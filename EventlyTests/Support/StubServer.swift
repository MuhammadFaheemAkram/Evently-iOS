//
//  StubServer.swift
//  EventlyTests
//
//  Created by BitFuse on 25/11/2026.
//

import Foundation
@testable import Evently

/// A fake Evently API for one test (Phase 9A). No real network.
///
/// `session` is a `URLSession` whose requests never leave the process:
/// `StubURLProtocol` answers them by calling `handler`, and every request is
/// recorded for the test to inspect.
///
/// Each server has its own id, sent in a header, so tests can run IN PARALLEL
/// with their own servers (MovieExplorer's stub used one shared static
/// answer, which forced those tests to take turns).
nonisolated final class StubServer: @unchecked Sendable {
    struct Response: Sendable {
        var status = 200
        var body = Data()
        /// A transport failure instead of an answer (e.g. `.cannotConnectToHost`).
        var error: URLError?
        /// Wait before answering: lets a test keep a request "in flight".
        var delay: TimeInterval = 0
        /// Response headers, e.g. `Retry-After` on a 429 (Phase 9A).
        var headers: [String: String] = [:]

        static func json(_ text: String, status: Int = 200, delay: TimeInterval = 0, headers: [String: String] = [:]) -> Response {
            Response(status: status, body: Data(text.utf8), delay: delay, headers: headers)
        }

        /// Phase 9B: a Server-Sent Events response. The fake delivers it all
        /// at once and then ENDS it, which the app treats as a dropped stream.
        static func stream(_ text: String, status: Int = 200) -> Response {
            Response(status: status, body: Data(text.utf8), headers: ["Content-Type": "text/event-stream"])
        }

        static let noContent = Response(status: 204)
        static let offline = Response(error: URLError(.cannotConnectToHost))
    }

    struct Recorded: Sendable {
        let method: String
        let path: String          // e.g. "/api/v1/events"
        let query: String?
        let authorization: String?
        /// Every request header (e.g. `Idempotency-Key`, `Content-Type`).
        let headers: [String: String]
        let body: Data?

        func header(_ name: String) -> String? {
            headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
        }

        var bodyText: String { body.map { String(decoding: $0, as: UTF8.self) } ?? "" }
        var bodyJSON: [String: Any] {
            (body.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
        }
    }

    typealias Handler = @Sendable (_ method: String, _ path: String, _ request: URLRequest) -> Response

    let id = UUID().uuidString
    let session: URLSession
    private let handler: Handler
    private let lock = NSLock()
    private var recorded: [Recorded] = []

    /// - Parameter handler: the fake API. `path` is relative to `/api/v1/`,
    ///   e.g. "events" or "events/<id>/rsvp".
    init(handler: @escaping Handler) {
        self.handler = handler
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        configuration.httpAdditionalHeaders = [StubURLProtocol.serverHeader: id]
        session = URLSession(configuration: configuration)
        StubURLProtocol.register(self)
    }

    deinit { StubURLProtocol.unregister(id) }

    var requests: [Recorded] {
        lock.withLock { recorded }
    }

    func requests(_ method: String, _ path: String) -> [Recorded] {
        requests.filter { $0.method == method && $0.path == "/api/v1/" + path }
    }

    fileprivate func answer(_ request: URLRequest, body: Data?) -> Response {
        let fullPath = request.url?.path() ?? ""
        let entry = Recorded(
            method: request.httpMethod ?? "GET",
            path: fullPath,
            query: request.url?.query(),
            authorization: request.value(forHTTPHeaderField: "Authorization"),
            headers: request.allHTTPHeaderFields ?? [:],
            body: body
        )
        lock.withLock { recorded.append(entry) }
        let relative = fullPath.replacingOccurrences(of: "/api/v1/", with: "")
        return handler(entry.method, relative, request)
    }
}

/// The `URLProtocol` behind every `StubServer.session`. URLSession calls it on
/// its own threads, hence `nonisolated` and the lock.
nonisolated final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    static let serverHeader = "X-Stub-Server"

    private static let lock = NSLock()
    nonisolated(unsafe) private static var servers: [String: StubServer] = [:]

    static func register(_ server: StubServer) {
        lock.withLock { servers[server.id] = server }
    }

    static func unregister(_ id: String) {
        lock.withLock { servers[id] = nil }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let id = request.value(forHTTPHeaderField: Self.serverHeader) ?? ""
        guard let server = Self.lock.withLock({ Self.servers[id] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotConnectToHost))
            return
        }
        // URLSession moves the body into a stream before protocols see it.
        let body = request.httpBody ?? request.httpBodyStream.map(Self.readAll)
        let response = server.answer(request, body: body)

        let deliver: @Sendable () -> Void = { [self] in
            if let error = response.error {
                client?.urlProtocol(self, didFailWithError: error)
                return
            }
            let http = HTTPURLResponse(url: request.url!, statusCode: response.status, httpVersion: nil, headerFields: response.headers)!
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: response.body)
            client?.urlProtocolDidFinishLoading(self)
        }
        if response.delay > 0 {
            DispatchQueue.global().asyncAfter(deadline: .now() + response.delay, execute: deliver)
        } else {
            deliver()
        }
    }

    override func stopLoading() {}

    private static func readAll(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

// MARK: - Recorded API responses

private final class BundleToken {}

/// JSON recorded from the running Evently API on 2026-11-26 as the demo
/// attendee (`EventlyTests/Fixtures`); the two ticket files were recorded
/// for the Android app's contract tests. To refresh one, save the API's
/// answer again, e.g. `curl -s localhost:8002/api/v1/events?limit=50`.
nonisolated enum Fixture {
    static func text(_ name: String, extension fileExtension: String = "json") -> String {
        guard let url = Bundle(for: BundleToken.self).url(forResource: name, withExtension: fileExtension),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { fatalError("Missing fixture \(name).\(fileExtension)") }
        return text
    }

    /// Phase 9B: live_stream.txt, the first 2 s of
    /// `curl -N localhost:8002/api/v1/events/<Design Systems Summit>/live`.
    static var liveStream: String { text("live_stream", extension: "txt") }

    /// Phase 9B: one `event: seats` message with other numbers, in the
    /// server's exact format (`sse_message()` in app/services/live_stream.py).
    static func seatsMessage(seatsLeft: Int, attendeeCount: Int, standard: Int, vip: Int, eventId: String = designSummitId) -> String {
        "event: seats\ndata: {\"eventId\": \"\(eventId)\", \"seatsLeft\": \(seatsLeft), \"attendeeCount\": \(attendeeCount), "
            + "\"ticketTypes\": [{\"id\": \"\(standardOptionId)\", \"kind\": \"STANDARD\", \"seatsLeft\": \(standard)}, "
            + "{\"id\": \"\(vipOptionId)\", \"kind\": \"VIP\", \"seatsLeft\": \(vip)}]}\n\n"
    }

    /// Phase 9B: what the server sends when the event is cancelled while watched.
    static let closedMessage = "event: closed\ndata: {\"reason\": \"The event is no longer available.\"}\n\n"

    /// Phase 9B: settings.json (recorded for Android 8B) with other values.
    static func settings(notificationsEnabled: Bool = true, reminderMinutesBefore: Int = 60, preferredCity: String? = nil) -> String {
        var object = object("settings") as! [String: Any]
        object["notificationsEnabled"] = notificationsEnabled
        object["reminderMinutesBefore"] = reminderMinutesBefore
        object["preferredCity"] = preferredCity ?? NSNull()
        return text(of: object)
    }

    // Ids in those recordings.
    static let designSummitId = "519809bc-5302-40b9-99c1-a916c6528c45"
    /// Design Systems Summit's two ticket types (event_detail.json).
    static let standardOptionId = "96e5a868-41fb-4392-8d9f-d4f824f06885"   // 49.00, 40 seats left
    static let vipOptionId = "164be320-605a-4db9-971d-6fe1891e33ef"        // 149.00, 4 seats left
    /// Its organizer (organizer.json; the only event in organizer_events.json).
    static let designLoopId = "31bfc17d-00b1-4ad4-9bc5-2d568ad7599a"
    static let composeClinicId = "09e93ae7-6663-468b-acd7-09f9058ec239"   // ONLINE, featured
    static let founderBreakfastId = "fbe69413-2933-49b0-a6af-d74e2ec3d663" // not featured
    static let learningHabitsId = "bfbefe0c-2f75-4854-ab75-10b4eeb7ed5f"  // HYBRID
    /// The one recorded ticket (tickets_upcoming.json / ticket_cancelled.json),
    /// for "Android Builders Connect", an event NOT in events_page.json.
    static let ticketId = "05935038-3954-422f-b480-edc7b7455e91"
    static let androidBuildersId = "3c892475-5d80-4b6c-9210-ba7abbd0fd65"

    // MARK: Editing a recording
    //
    // Some tests need a variation of a real answer (a sold-out ticket type, a
    // category the app doesn't know). Editing the RECORDED JSON keeps every
    // other field exactly as the server sends it.

    static func object(_ name: String) -> Any {
        try! JSONSerialization.jsonObject(with: Data(text(name).utf8))
    }

    static func text(of object: Any) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    /// event_detail.json, changed by `edit`.
    static func eventDetail(_ edit: (inout [String: Any]) -> Void) -> String {
        var detail = object("event_detail") as! [String: Any]
        edit(&detail)
        return text(of: detail)
    }

    /// event_detail.json with its ticket types changed by `edit`.
    static func eventDetail(ticketTypes edit: (inout [[String: Any]]) -> Void) -> String {
        eventDetail { detail in
            var types = detail["ticketTypes"] as! [[String: Any]]
            edit(&types)
            detail["ticketTypes"] = types
        }
    }

    /// A page of events (`{"items": [...]}`) from a recorded page, changed by `edit`.
    static func eventsPage(_ name: String = "events_page", _ edit: (inout [[String: Any]]) -> Void) -> String {
        var page = object(name) as! [String: Any]
        var items = page["items"] as! [[String: Any]]
        edit(&items)
        page["items"] = items
        return text(of: page)
    }

    /// The recorded ticket, moved to another event / ticket kind / status:
    /// what POST /events/{id}/rsvp or …/cancel would answer for THAT event.
    static func ticket(
        eventId: String = designSummitId,
        eventTitle: String = "Design Systems Summit",
        kind: String = "VIP",
        status: String = "REGISTERED"
    ) -> String {
        var ticket = (object("tickets_upcoming") as! [[String: Any]])[0]
        var event = ticket["event"] as! [String: Any]
        event["id"] = eventId
        event["title"] = eventTitle
        ticket["event"] = event
        var type = ticket["ticketType"] as! [String: Any]
        type["kind"] = kind
        ticket["ticketType"] = type
        ticket["status"] = status
        return text(of: ticket)
    }

    /// me.json with another name (what PATCH /auth/me answers after a rename).
    static func me(fullName: String) -> String {
        var me = object("me") as! [String: Any]
        me["fullName"] = fullName
        return text(of: me)
    }

    /// POST /auth/login and /auth/refresh (OAuth2: snake_case).
    static func tokens(access: String, refresh: String) -> String {
        #"{"access_token":"\#(access)","refresh_token":"\#(refresh)","token_type":"bearer","expires_in":3600}"#
    }
}

/// A fake Evently API answering every GET with its recording, and writes
/// with what the real server would send back. Tests that need something
/// else (an error, a delay) pass their own handler, or wrap this one.
nonisolated enum RecordedEvently {
    static func response(_ method: String, _ path: String, _ request: URLRequest) -> StubServer.Response {
        let query = request.url?.query() ?? ""
        switch (method, path) {
        case ("GET", "events"):
            if query.contains("featured=true") { return .json(Fixture.text("events_featured")) }
            if query.contains("q=") { return .json(Fixture.text("search_workshop")) }
            return .json(Fixture.text("events_page"))
        case ("GET", "me/saved-events"): return .json(Fixture.text("saved_events"))
        case ("GET", "me/tickets"):
            return .json(query.contains("when=past") ? "[]" : Fixture.text("tickets_upcoming"))
        case ("GET", "auth/me"): return .json(Fixture.text("me"))
        case ("PATCH", "auth/me"): return .json(Fixture.text("me"))
        case ("PUT", _), ("DELETE", _): return .noContent
        case ("POST", "auth/logout"): return .noContent
        // Phase 9B
        case ("GET", "settings"), ("PATCH", "settings"): return .json(Fixture.text("settings"))
        case ("GET", "me/notifications"): return .json(Fixture.text("notifications"))
        default: break
        }
        if method == "GET", path.hasPrefix("events/"), path.hasSuffix("/live") {
            return .stream(Fixture.liveStream)
        }
        if method == "GET", path.hasPrefix("events/"), path.hasSuffix("/sessions") { return .json(Fixture.text("sessions")) }
        if method == "GET", path.hasPrefix("events/") { return .json(Fixture.text("event_detail")) }
        if method == "GET", path.hasPrefix("organizers/"), path.hasSuffix("/events") { return .json(Fixture.text("organizer_events")) }
        if method == "GET", path.hasPrefix("organizers/") { return .json(Fixture.text("organizer")) }
        if method == "POST", path.hasSuffix("/rsvp") { return .json(Fixture.text("tickets_upcoming").trimmedToFirstElement, status: 201) }
        if method == "POST", path.hasSuffix("/cancel") { return .json(Fixture.text("ticket_cancelled")) }
        return .json(#"{"detail":"Not found.","code":"NOT_FOUND"}"#, status: 404)
    }

    static func server() -> StubServer {
        StubServer { method, path, request in response(method, path, request) }
    }

    /// The recorded API, except where `override` returns an answer (nil =
    /// "answer as recorded"). E.g. a 404 for one event, a failing RSVP.
    static func server(override: @escaping @Sendable (_ method: String, _ path: String, _ request: URLRequest) -> StubServer.Response?) -> StubServer {
        StubServer { method, path, request in
            override(method, path, request) ?? response(method, path, request)
        }
    }

    /// Phase 9B: the recorded API, but `GET /events` answers in pages of 5
    /// like the real server (`limit=5`): events_page_1.json has a
    /// `nextCursor`, the request with that cursor gets events_page_2.json.
    /// (The plain `server()` answers all 7 at once, as for a big `limit`.)
    static func pagedServer(
        override: @escaping @Sendable (_ method: String, _ path: String, _ request: URLRequest) -> StubServer.Response? = { _, _, _ in nil }
    ) -> StubServer {
        StubServer { method, path, request in
            if let answer = override(method, path, request) { return answer }
            let query = request.url?.query() ?? ""
            if method == "GET", path == "events", !query.contains("featured=true"), !query.contains("q=") {
                return .json(Fixture.text(query.contains("cursor=") ? "events_page_2" : "events_page_1"))
            }
            return response(method, path, request)
        }
    }

    /// The recorded API behind a switch: while `isOnline` is false every
    /// request fails like a phone in airplane mode.
    static func server(isOnline: Flag) -> StubServer {
        StubServer { method, path, request in
            isOnline.value ? response(method, path, request) : .offline
        }
    }
}

/// A thread-safe Bool a fake server's handler can read (it runs on
/// URLSession's threads, the test on the main actor).
nonisolated final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Bool

    init(_ value: Bool) { stored = value }

    var value: Bool {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

/// A thread-safe counter: "how many times was this called?" from a handler.
nonisolated final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    /// Adds one and returns the new count (1 on the first call).
    func next() -> Int {
        lock.withLock {
            count += 1
            return count
        }
    }
}

private extension String {
    /// "[{...}]" -> "{...}": one ticket out of a recorded list.
    nonisolated var trimmedToFirstElement: String {
        guard let data = data(using: .utf8),
              let list = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let first = list.first,
              let one = try? JSONSerialization.data(withJSONObject: first)
        else { return self }
        return String(decoding: one, as: UTF8.self)
    }
}
