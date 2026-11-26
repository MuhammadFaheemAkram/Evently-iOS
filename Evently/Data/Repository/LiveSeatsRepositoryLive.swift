//
//  LiveSeatsRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: keeps one live connection open while the stream is iterated,
/// and writes every update into SwiftData.
///
/// Why SwiftData and not straight to the screen? Event Detail, RSVP and
/// Discover all read the cached event. One write, and every screen that
/// re-reads shows the new numbers, also after this screen has closed.
///
/// RECONNECTING. A phone loses its connection all the time (a lift, Wi-Fi to
/// 4G). So a dropped stream is retried, waiting longer each time (3, 6, 12,
/// 24, then 30 s), so a server that is down isn't hammered by every phone at
/// once. An update that arrives resets the wait. (Android: the same loop in a
/// `flow { }`; the backend retries its notifications the same way.)
///
/// It ends when the CALLER stops iterating: cancellation interrupts the
/// sleep or the open connection.
final class LiveSeatsRepositoryLive: LiveSeatsRepository {
    private let source: any LiveSeatsSource
    private let store: EventStore
    private let retryDelay: (Int) -> Duration

    /// - Parameter retryDelay: the wait before reconnect attempt n (1, 2, 3…);
    ///   tests pass `{ _ in .zero }`.
    init(source: any LiveSeatsSource, store: EventStore, retryDelay: @escaping (Int) -> Duration = LiveRetryPolicy.delay) {
        self.source = source
        self.store = store
        self.retryDelay = retryDelay
    }

    func watch(eventId: String) -> AsyncStream<LiveStatus> {
        AsyncStream { continuation in
            let task = Task {
                await self.run(eventId: eventId, continuation: continuation)
                continuation.finish()
            }
            // The caller stopped iterating (screen gone): stop everything.
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func run(eventId: String, continuation: AsyncStream<LiveStatus>.Continuation) async {
        continuation.yield(.connecting)
        var failures = 0
        while !Task.isCancelled {
            var endedReason: String?
            do {
                for try await message in source.open(eventId: eventId) {
                    switch message {
                    case let .seats(seats):
                        save(seats)
                        failures = 0
                        continuation.yield(.live)
                    case let .closed(reason):
                        endedReason = reason
                    }
                }
            } catch {
                // Dropped, timed out or an unreadable message: retried below.
                // (Cancellation lands here too; the check below ends the loop.)
            }
            if Task.isCancelled { return }

            if let endedReason {
                continuation.yield(.ended(reason: endedReason))
                return
            }
            failures += 1
            let wait = retryDelay(failures)
            continuation.yield(.reconnecting(delaySeconds: Int(wait.components.seconds)))
            do {
                try await Task.sleep(for: wait)
            } catch {
                return // cancelled while waiting
            }
        }
    }

    /// The new numbers into the cached event and its ticket types.
    private func save(_ seats: LiveSeatsDTO) {
        guard let event = try? store.event(id: seats.eventId) else { return }
        event.seatsLeft = seats.seatsLeft
        event.attendeeCount = seats.attendeeCount
        let liveSeats = Dictionary(seats.ticketTypes.map { ($0.id, $0.seatsLeft) }, uniquingKeysWith: { first, _ in first })
        event.ticketOptions = event.ticketOptions.map { option in
            liveSeats[option.id].map(option.withSeatsLeft) ?? option
        }
        try? store.save()
    }
}

/// How long to wait before reconnect attempt number `failures` (1, 2, 3…).
nonisolated enum LiveRetryPolicy {
    static func delay(_ failures: Int) -> Duration {
        let seconds = min(3 << min(failures - 1, 4), 30) // 3, 6, 12, 24, 30, 30…
        return .seconds(seconds)
    }
}
