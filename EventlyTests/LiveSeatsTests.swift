//
//  LiveSeatsTests.swift
//  EventlyTests
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9B: the SSE parser, the stream reader, the reconnecting repository
/// and the two screens that show live seats.
@MainActor
@Suite("Live seats (Server-Sent Events)", .serialized)
struct LiveSeatsTests {

    // MARK: - Parser

    private func parse(_ text: String) -> [ServerSentEvent] {
        var parser = SSEParser()
        return text.components(separatedBy: "\n").compactMap { parser.feed(line: $0) }
    }

    // The recorded stream: "retry: 3000", an empty line, then one message.
    @Test("The recorded stream gives one seats message; retry is ignored")
    func parsesRecordedStream() throws {
        let events = parse(Fixture.liveStream)
        #expect(events.count == 1)
        let event = try #require(events.first)
        #expect(event.event == "seats")
        let seats = try JSONDecoder().decode(LiveSeatsDTO.self, from: Data(event.data.utf8))
        #expect(seats.eventId == Fixture.designSummitId)
        #expect(seats.seatsLeft == 44)
        #expect(seats.attendeeCount == 96)
        #expect(seats.ticketTypes.map(\.seatsLeft) == [40, 4])
    }

    // An empty line ends a message: the reason `bytes.lines` can't be used
    // (it drops empty lines).
    @Test("Keep-alive comments are ignored; data lines join; no event name means message")
    func parserRules() {
        let events = parse(": keep-alive\n\ndata: one\ndata: two\n\nevent: closed\ndata:{\"reason\":\"x\"}\n\n")
        #expect(events == [
            ServerSentEvent(event: "message", data: "one\ntwo"),
            ServerSentEvent(event: "closed", data: "{\"reason\":\"x\"}"),
        ])
    }

    @Test("Nothing is dispatched until the empty line arrives")
    func waitsForEmptyLine() {
        var parser = SSEParser()
        #expect(parser.feed(line: "event: seats") == nil)
        #expect(parser.feed(line: "data: {}") == nil)
        #expect(parser.feed(line: "") == ServerSentEvent(event: "seats", data: "{}"))
    }

    // MARK: - Stream reader

    private func messages(from server: StubServer) async -> (messages: [LiveSeatsMessage], error: Error?) {
        let source = SSELiveSeatsSource(session: server.session)
        var messages: [LiveSeatsMessage] = []
        do {
            for try await message in source.open(eventId: Fixture.designSummitId) {
                messages.append(message)
            }
            return (messages, nil)
        } catch {
            return (messages, error)
        }
    }

    // The fake delivers the recording and ENDS the response; the server
    // never does that without "event: closed", so it counts as a drop.
    @Test("Reads the recorded stream, then reports the dropped connection")
    func readsAndReportsDrop() async throws {
        let server = RecordedEvently.server()
        let result = await messages(from: server)

        #expect(result.messages.count == 1)
        guard case let .seats(seats)? = result.messages.first else {
            Issue.record("expected a seats message")
            return
        }
        #expect(seats.seatsLeft == 44)
        #expect(result.error as? AppError == .network) // → the repository reconnects

        let request = try #require(server.requests("GET", "events/\(Fixture.designSummitId)/live").first)
        #expect(request.header("Accept") == "text/event-stream")
    }

    @Test("event: closed ends the stream without an error")
    func closedEndsStream() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream("retry: 3000\n\n" + Fixture.closedMessage) : nil
        }
        let result = await messages(from: server)
        #expect(result.error == nil)
        guard case let .closed(reason)? = result.messages.last else {
            Issue.record("expected closed")
            return
        }
        #expect(reason == "The event is no longer available.")
    }

    // Retrying can't help with these two: the stream reports "closed".
    @Test("404 and 503 end the stream for good", arguments: [
        (404, "This event is no longer available."),
        (503, "Live updates are not available right now."),
    ])
    func endsOnStatus(status: Int, reason: String) async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .json(#"{"detail":"x","code":"X"}"#, status: status) : nil
        }
        let result = await messages(from: server)
        #expect(result.error == nil)
        guard case let .closed(text)? = result.messages.first else {
            Issue.record("expected closed")
            return
        }
        #expect(text == reason)
    }

    // MARK: - Repository

    /// The first `count` statuses of a watch (then stops watching).
    private func statuses(_ env: AppEnvironment, count: Int) async -> [LiveStatus] {
        var statuses: [LiveStatus] = []
        for await status in env.liveSeatsRepository.watch(eventId: Fixture.designSummitId) {
            statuses.append(status)
            if statuses.count == count { break }
        }
        return statuses
    }

    // The numbers go into the CACHE: every screen that reads the event sees them.
    @Test("An update is written into the cached event and its ticket types")
    func writesIntoCache() async throws {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream(Fixture.seatsMessage(seatsLeft: 43, attendeeCount: 97, standard: 39, vip: 4)) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)

        #expect(await statuses(env, count: 2) == [.connecting, .live])

        let event = try #require(try env.eventRepository.event(id: Fixture.designSummitId))
        #expect(event.seatsLeft == 43)
        #expect(event.attendeeCount == 97)
        #expect(event.ticketOptions.first { $0.id == Fixture.standardOptionId }?.seatsLeft == 39)
        #expect(event.ticketOptions.first { $0.id == Fixture.vipOptionId }?.seatsLeft == 4)
    }

    // A phone loses its connection all the time: the stream comes back.
    @Test("A dropped stream reconnects")
    func reconnects() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)

        let seen = await statuses(env, count: 4)
        #expect(seen == [.connecting, .live, .reconnecting(delaySeconds: 0), .live]) // zero wait in tests
        #expect(server.requests("GET", "events/\(Fixture.designSummitId)/live").count >= 2)
    }

    @Test("event: closed ends watching, with no reconnect")
    func closedStopsWatching() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream(Fixture.closedMessage) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)

        var seen: [LiveStatus] = []
        for await status in env.liveSeatsRepository.watch(eventId: Fixture.designSummitId) {
            seen.append(status) // the loop ends by itself
        }
        #expect(seen == [.connecting, .ended(reason: "The event is no longer available.")])
        #expect(server.requests("GET", "events/\(Fixture.designSummitId)/live").count == 1)
    }

    // So a server that is down isn't hammered by every phone at once.
    @Test("Reconnect waits grow: 3, 6, 12, 24, then 30 s")
    func backoff() {
        #expect((1...7).map { LiveRetryPolicy.delay($0) } == [3, 6, 12, 24, 30, 30, 30].map { Duration.seconds($0) })
    }

    @Test("The labels match the Android app's")
    func labels() {
        #expect(LiveStatus.connecting.label == nil)
        #expect(LiveStatus.live.label == "● Live: updates as people book")
        #expect(LiveStatus.reconnecting(delaySeconds: 6).label == "Live updates paused, retrying in 6 s")
        #expect(LiveStatus.ended(reason: "Gone.").label == "Gone.")
    }

    // MARK: - Screens

    @Test("Event Detail shows the live numbers while it watches")
    func eventDetailUpdates() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream(Fixture.seatsMessage(seatsLeft: 43, attendeeCount: 97, standard: 39, vip: 4)) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = EventDetailViewModel(
            eventId: Fixture.designSummitId,
            eventRepository: env.eventRepository,
            savedEventRepository: env.savedEventRepository,
            organizerRepository: env.organizerRepository,
            scheduleRepository: env.scheduleRepository,
            reminderRepository: env.reminderRepository,
            liveSeatsRepository: env.liveSeatsRepository
        )
        await vm.onAppear()
        #expect(vm.state.event?.seatsLeft == 44) // the detail's number

        let watching = Task { await vm.watchLive() } // what the screen's .task does
        #expect(await waitUntil { vm.state.event?.seatsLeft == 43 })
        #expect(vm.state.event?.attendeeCount == 97)
        #expect(vm.state.liveLabel != nil)
        watching.cancel() // the screen went away
        await watching.value
    }

    @Test("Event Detail shows why live updates ended")
    func eventDetailEnded() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream(Fixture.closedMessage) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = EventDetailViewModel(
            eventId: Fixture.designSummitId,
            eventRepository: env.eventRepository,
            savedEventRepository: env.savedEventRepository,
            organizerRepository: env.organizerRepository,
            scheduleRepository: env.scheduleRepository,
            reminderRepository: env.reminderRepository,
            liveSeatsRepository: env.liveSeatsRepository
        )
        await vm.watchLive() // returns by itself after "closed"
        #expect(vm.state.liveLabel == "The event is no longer available.")
    }

    // The VIP type sells out while the form is open: it can't be chosen.
    @Test("RSVP: a type that sells out live can't be chosen")
    func rsvpSoldOutLive() async {
        let server = RecordedEvently.server { _, path, _ in
            path.hasSuffix("/live") ? .stream(Fixture.seatsMessage(seatsLeft: 40, attendeeCount: 100, standard: 40, vip: 0)) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = RSVPViewModel(
            eventId: Fixture.designSummitId,
            eventRepository: env.eventRepository,
            rsvpRepository: env.rsvpRepository,
            reminderRepository: env.reminderRepository,
            liveSeatsRepository: env.liveSeatsRepository
        )
        await vm.onAppear()
        #expect(vm.state.selectedOptionId == Fixture.standardOptionId)

        let watching = Task { await vm.watchLive() }
        #expect(await waitUntil { vm.state.options.first { $0.id == Fixture.vipOptionId }?.isSoldOut == true })
        watching.cancel()
        await watching.value

        let vip = vm.state.options.first { $0.id == Fixture.vipOptionId }!
        vm.selectOption(vip)
        #expect(vm.state.selectedOptionId == Fixture.standardOptionId) // unchanged
    }
}
