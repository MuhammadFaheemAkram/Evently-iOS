//
//  PagingAndInboxTests.swift
//  EventlyTests
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9B: "Load more" with the server's cursor, and the Notifications
/// screen (`GET /me/notifications`).
@MainActor
@Suite("Load more and notifications", .serialized)
struct PagingAndInboxTests {

    private static let page1Cursor: String = {
        let page = Fixture.object("events_page_1") as! [String: Any]
        return page["nextCursor"] as! String
    }()

    private func upcomingRequests(_ server: StubServer) -> [StubServer.Recorded] {
        server.requests("GET", "events").filter { !($0.query ?? "").contains("featured=true") }
    }

    // MARK: - Repository

    @Test("A refresh asks for 5 events and remembers the next cursor")
    func firstPage() async throws {
        let server = RecordedEvently.pagedServer()
        let env = TestSupport.makeEnvironment(server: server)

        try await env.eventRepository.refreshEvents()

        let request = try #require(upcomingRequests(server).first)
        #expect(request.query?.contains("limit=5") == true)
        #expect(env.eventRepository.canLoadMoreUpcoming)
        #expect(try env.eventRepository.upcomingEvents().count == 5) // both featured are on page 1
    }

    @Test("Load more sends the cursor and adds the next page")
    func nextPage() async throws {
        let server = RecordedEvently.pagedServer()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        try await env.eventRepository.loadMoreUpcoming()

        let request = try #require(upcomingRequests(server).last)
        #expect(request.query?.contains("cursor=\(Self.page1Cursor)") == true)
        #expect(try env.eventRepository.upcomingEvents().count == 7)
        #expect(try env.eventRepository.event(id: Fixture.learningHabitsId) != nil) // from page 2
        #expect(!env.eventRepository.canLoadMoreUpcoming) // page 2 had no nextCursor

        try await env.eventRepository.loadMoreUpcoming() // nothing left: no request
        #expect(upcomingRequests(server).count == 2)
    }

    // A page that arrives after a pull-to-refresh started the list again
    // would carry a stale cursor: it's dropped.
    @Test("A page that arrives after a refresh is not used")
    func stalePageDropped() async throws {
        let server = RecordedEvently.pagedServer { method, path, request in
            guard method == "GET", path == "events", request.url?.query()?.contains("cursor=") == true else { return nil }
            return .json(Fixture.text("events_page_2"), delay: 0.4)
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        let loading = Task { try await env.eventRepository.loadMoreUpcoming() }
        #expect(await waitUntil { upcomingRequests(server).contains { $0.query?.contains("cursor=") == true } })
        try await env.eventRepository.refreshEvents() // while page 2 is on its way
        try await loading.value

        #expect(try env.eventRepository.event(id: Fixture.learningHabitsId) == nil)
        #expect(env.eventRepository.canLoadMoreUpcoming) // still page 1's cursor
    }

    // MARK: - Discover

    @Test("Discover shows Load more while the server has pages")
    func discoverLoadMore() async throws {
        let env = TestSupport.makeEnvironment(server: RecordedEvently.pagedServer())
        let vm = DiscoverViewModel(eventRepository: env.eventRepository, savedEventRepository: env.savedEventRepository)

        await vm.onAppear()
        #expect(vm.state.upcoming.count == 5)
        #expect(vm.state.canLoadMore)

        await vm.loadMore()
        #expect(vm.state.upcoming.count == 7)
        #expect(!vm.state.canLoadMore)
        #expect(!vm.state.isLoadingMore)
    }

    @Test("A failed Load more keeps the list and says why")
    func discoverLoadMoreFails() async throws {
        let server = RecordedEvently.pagedServer { method, path, request in
            method == "GET" && path == "events" && request.url?.query()?.contains("cursor=") == true ? .offline : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        let vm = DiscoverViewModel(eventRepository: env.eventRepository, savedEventRepository: env.savedEventRepository)
        await vm.onAppear()

        await vm.loadMore()

        #expect(vm.state.upcoming.count == 5)
        #expect(vm.state.errorMessage != nil)
        #expect(vm.state.canLoadMore) // try again
    }

    // MARK: - Notifications

    @Test("The recorded notification is mapped for the screen")
    func inboxMapping() async throws {
        let env = TestSupport.makeEnvironment()
        let items = try await env.inboxRepository.notifications()

        let item = try #require(items.first)
        #expect(items.count == 1)
        #expect(item.kind == "RSVP_CONFIRMED")
        #expect(item.kindLabel == "Booking")
        #expect(item.title == "You're going to Urban 5K Run Club")
        #expect(item.eventId == "6cc86b73-4647-4945-aa20-92c1fcfb9609")
        // 2026-11-25T07:04:58.757928Z
        #expect(abs(item.sentAt.timeIntervalSince1970 - 1_795_590_298.757928) < 0.001)
    }

    @Test("Kinds this app doesn't know still show")
    func unknownKind() {
        let item = InboxItem(id: "1", kind: "EVENT_MOVED", eventId: "e", title: "t", body: "b", sentAt: .now)
        #expect(item.kindLabel == "Update")
    }

    @Test("Notifications screen: list, empty, and offline")
    func notificationsScreen() async {
        let loaded = NotificationsViewModel(inboxRepository: TestSupport.makeEnvironment().inboxRepository)
        await loaded.refresh()
        #expect(loaded.state.items.count == 1)
        #expect(!loaded.state.isLoading)

        let empty = NotificationsViewModel(inboxRepository: TestSupport.makeEnvironment(server: RecordedEvently.server { _, path, _ in
            path == "me/notifications" ? .json("[]") : nil
        }).inboxRepository)
        await empty.refresh()
        #expect(empty.state.items.isEmpty)
        #expect(empty.state.errorMessage == nil)

        let offline = NotificationsViewModel(inboxRepository: TestSupport.makeEnvironment(server: TestSupport.offlineServer()).inboxRepository)
        await offline.refresh()
        #expect(offline.state.errorMessage == AppError.network.errorDescription)
    }
}
