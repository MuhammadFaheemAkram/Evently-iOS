//
//  LiveSeatsSource.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: what one live stream can say.
enum LiveSeatsMessage {
    case seats(LiveSeatsDTO)
    /// The stream is over for good: don't reconnect.
    case closed(reason: String)
}

/// Phase 9B: ONE connection to `GET /events/{id}/live`, as an async sequence.
///
/// The stream:
/// - yields `.seats` for every `event: seats`;
/// - yields `.closed` and finishes for `event: closed` (or a 404 / 503:
///   trying again can't help);
/// - FAILS when the connection drops: the caller decides whether to
///   reconnect (`LiveSeatsRepositoryLive` does, with backoff).
///
/// A protocol so the repository tests can use a scripted stream.
protocol LiveSeatsSource {
    func open(eventId: String) -> AsyncThrowingStream<LiveSeatsMessage, Error>
}

/// The real one: `URLSession.bytes(for:)` + a small SSE parser.
///
/// SERVER-SENT EVENTS. An ordinary HTTP GET whose response never ends. The
/// server writes text messages into it, each ended by an EMPTY line:
///
///     retry: 3000                     <- reconnect advice for browsers
///
///     event: seats
///     data: {"seatsLeft": 44, ...}
///
///     : keep-alive                    <- a comment every ~15 s
///
/// Android uses OkHttp's `okhttp-sse` library. iOS has no SSE API (only
/// Safari's JavaScript `EventSource`), so the parser is ours, ~40 lines.
///
/// WHY NOT `bytes.lines`? Measured: `AsyncLineSequence` returned 4 lines for
/// a stream with 8, it DROPS EMPTY LINES. The empty line is what ends an SSE
/// message, so the bytes are split into lines here instead.
final class SSELiveSeatsSource: LiveSeatsSource {
    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL = APIConfiguration.baseURL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func open(eventId: String) -> AsyncThrowingStream<LiveSeatsMessage, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await self.read(eventId: eventId, into: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            // The screen went away (its task was cancelled): close the HTTP
            // connection. The server notices and unsubscribes this phone.
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func read(eventId: String, into continuation: AsyncThrowingStream<LiveSeatsMessage, Error>.Continuation) async throws {
        var request = URLRequest(url: baseURL.appending(path: "events/\(eventId.lowercased())/live"))
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        // The longest allowed SILENCE between two bytes, not the length of the
        // stream. The server sends a keep-alive every ~15 s, so 45 s of
        // nothing means the connection is dead. (Android: a separate OkHttp
        // client with a 45 s read timeout.)
        request.timeoutInterval = 45

        let bytes: URLSession.AsyncBytes
        let response: URLResponse
        do {
            (bytes, response) = try await session.bytes(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.network
        }

        switch (response as? HTTPURLResponse)?.statusCode {
        case 200:
            break
        case 404:
            continuation.yield(.closed(reason: "This event is no longer available."))
            return
        case 503:
            continuation.yield(.closed(reason: "Live updates are not available right now."))
            return
        default:
            throw AppError.network
        }

        var parser = SSEParser()
        var line: [UInt8] = []
        do {
            for try await byte in bytes {
                guard byte == UInt8(ascii: "\n") else {
                    line.append(byte)
                    continue
                }
                if line.last == UInt8(ascii: "\r") { line.removeLast() } // "\r\n" endings
                let text = String(decoding: line, as: UTF8.self)
                line.removeAll(keepingCapacity: true)

                guard let message = parser.feed(line: text) else { continue }
                switch message.event {
                case "seats":
                    let seats = try JSONDecoder().decode(LiveSeatsDTO.self, from: Data(message.data.utf8))
                    continuation.yield(.seats(seats))
                case "closed":
                    let closed = try? JSONDecoder().decode(LiveClosedDTO.self, from: Data(message.data.utf8))
                    continuation.yield(.closed(reason: closed?.reason ?? "The event is no longer available."))
                    return
                default:
                    break // an event type a newer server added: ignored
                }
            }
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is DecodingError {
            throw AppError.decoding
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw AppError.network // timed out, Wi-Fi lost, …
        }
        // The server ended the response WITHOUT "event: closed" (a restart, a
        // deploy): that's a dropped connection, so the caller reconnects.
        throw AppError.network
    }
}

/// One complete SSE message.
struct ServerSentEvent: Equatable {
    var event: String
    var data: String
}

/// Turns SSE lines into messages. Feed it one line at a time (without the
/// line ending); it returns a message when an empty line completes one.
///
/// The rules (from the HTML standard), as far as this app needs them:
/// - `field: value` (one space after the colon is dropped);
/// - a line starting with `:` is a comment (keep-alive): ignored;
/// - several `data:` lines are joined with "\n";
/// - no `event:` line means the type "message";
/// - `retry:` and `id:` are for browsers' automatic reconnect: ignored
///   (our reconnect is in `LiveSeatsRepositoryLive`).
struct SSEParser {
    private var eventName = ""
    private var dataLines: [String] = []

    mutating func feed(line: String) -> ServerSentEvent? {
        if line.isEmpty {
            defer { eventName = ""; dataLines = [] }
            guard !dataLines.isEmpty else { return nil } // e.g. after "retry: 3000"
            return ServerSentEvent(
                event: eventName.isEmpty ? "message" : eventName,
                data: dataLines.joined(separator: "\n")
            )
        }
        if line.hasPrefix(":") { return nil }

        let field: Substring
        var value: Substring
        if let colon = line.firstIndex(of: ":") {
            field = line[..<colon]
            value = line[line.index(after: colon)...]
            if value.hasPrefix(" ") { value = value.dropFirst() }
        } else {
            field = Substring(line)
            value = ""
        }

        switch field {
        case "event": eventName = String(value)
        case "data": dataLines.append(String(value))
        default: break
        }
        return nil
    }
}
