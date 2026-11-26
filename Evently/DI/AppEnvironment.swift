//
//  AppEnvironment.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// The single composition root for the app.
///
/// Constructs the model container, persistence stores, fake services, and the
/// repositories that feature layers depend on — all behind protocols, so tests
/// can swap in fakes and features never import concrete data types. Injected
/// into SwiftUI via `@Environment`.
@MainActor
@Observable
final class AppEnvironment {
    // Infrastructure
    let router: Router
    let clock: any Clock
    let modelContainer: ModelContainer
    let settings: SettingsStore

    // Phase 9A: the Evently API and who is logged in.
    let authSession: AuthSession
    let api: EventlyAPI
    let authRepository: AuthRepository

    // Repositories (protocol-typed so callers stay decoupled from Data/)
    let eventRepository: any EventRepository
    let savedEventRepository: any SavedEventRepository
    let searchRepository: any SearchRepository
    let rsvpRepository: any RsvpRepository
    let ticketRepository: any TicketRepository
    let scheduleRepository: any ScheduleRepository
    let organizerRepository: any OrganizerRepository
    let profileRepository: any ProfileRepository
    let settingsRepository: any SettingsRepository
    let reminderRepository: any ReminderRepository
    /// Phase 9B: live seats over SSE, and the server's notifications.
    let liveSeatsRepository: any LiveSeatsRepository
    let inboxRepository: any InboxRepository

    // Side-effect coordinators (behind protocols)
    let notificationScheduler: any NotificationScheduler
    let backgroundCoordinator: any BackgroundTaskCoordinator

    private let refreshAccountData: RefreshAccountDataUseCase

    /// - Parameters:
    ///   - authSession: Keychain-backed in the app; in-memory in tests/previews.
    ///   - urlSession: `.shared` in the app; a fake server in tests.
    ///   - liveRetryDelay: Phase 9B: the wait before a live reconnect; tests make it zero.
    ///   - phoneTimeZone: Phase 9B: the zone sent to the server; tests fix it.
    init(
        modelContainer: ModelContainer,
        authSession: AuthSession,
        urlSession: URLSession = .shared,
        router: Router = Router(),
        clock: any Clock = SystemClock(),
        settings: SettingsStore = SettingsStore(),
        notificationScheduler: any NotificationScheduler = UNNotificationScheduler(),
        backgroundCoordinator: (any BackgroundTaskCoordinator)? = nil,
        liveRetryDelay: @escaping (Int) -> Duration = LiveRetryPolicy.delay,
        phoneTimeZone: @escaping () -> String = { TimeZone.current.identifier }
    ) {
        self.router = router
        self.clock = clock
        self.modelContainer = modelContainer
        self.settings = settings
        self.notificationScheduler = notificationScheduler
        self.authSession = authSession

        let api = EventlyAPI(client: APIClient(session: urlSession, authSession: authSession))
        self.api = api

        // All stores share the container's main context (main-actor bound).
        let context = modelContainer.mainContext
        let eventStore = EventStore(context: context)
        let ticketStore = TicketStore(context: context)
        let scheduleStore = ScheduleStore(context: context)
        let recentSearchStore = RecentSearchStore(context: context)
        let profileStore = ProfileStore(context: context)
        let maintenanceStore = MaintenanceStore(context: context)

        let settingsRepository = SettingsRepositoryLive(api: api, store: settings)
        self.authRepository = AuthRepository(
            api: api,
            session: authSession,
            maintenanceStore: maintenanceStore,
            settingsRepository: settingsRepository,
            notificationScheduler: notificationScheduler
        )

        // Concrete locals (each a `@MainActor`, hence `Sendable`, class) so the
        // background work closures can capture just what they need — not `self`,
        // which isn't fully initialized yet.
        let eventRepository = EventRepositoryLive(api: api, store: eventStore)
        let savedEventRepository = SavedEventRepositoryLive(api: api, store: eventStore)
        let profileRepository = ProfileRepositoryLive(api: api, store: profileStore, phoneZone: phoneTimeZone)
        let ticketRepository = TicketRepositoryLive(api: api, store: ticketStore, profileStore: profileStore)
        let reminderRepository = ReminderRepositoryLive(
            scheduler: notificationScheduler,
            settings: settings,
            clock: clock
        )
        self.eventRepository = eventRepository
        self.savedEventRepository = savedEventRepository
        self.searchRepository = SearchRepositoryLive(
            api: api,
            store: eventStore,
            recentSearchStore: recentSearchStore,
            clock: clock
        )
        self.rsvpRepository = RsvpRepositoryLive(
            api: api,
            eventStore: eventStore,
            ticketStore: ticketStore,
            profileStore: profileStore
        )
        self.ticketRepository = ticketRepository
        self.scheduleRepository = ScheduleRepositoryLive(api: api, store: scheduleStore)
        self.organizerRepository = OrganizerRepositoryLive(api: api, store: eventStore)
        self.profileRepository = profileRepository
        self.settingsRepository = settingsRepository
        self.reminderRepository = reminderRepository
        // The same URLSession as the API, so tests can stub the stream too.
        self.liveSeatsRepository = LiveSeatsRepositoryLive(
            source: SSELiveSeatsSource(session: urlSession),
            store: eventStore,
            retryDelay: liveRetryDelay
        )
        self.inboxRepository = InboxRepositoryLive(api: api)
        self.refreshAccountData = RefreshAccountDataUseCase(
            profile: profileRepository,
            saved: savedEventRepository,
            tickets: ticketRepository,
            settings: settingsRepository
        )

        self.backgroundCoordinator = backgroundCoordinator ?? BGTaskCoordinator(
            eventSync: {
                // Logged out: nothing to sync (the requests would only fail).
                guard await authSession.isLoggedIn else { return }
                await Self.performEventSync(eventRepository: eventRepository)
            },
            reminderRefresh: {
                await Self.performReminderRefresh(
                    eventRepository: eventRepository,
                    savedEventRepository: savedEventRepository,
                    reminderRepository: reminderRepository
                )
            }
        )
    }

    /// Phase 9A: the profile, saved events and tickets from the server.
    /// Called when the app opens logged in (incl. right after login); Discover
    /// refreshes the events itself.
    func refreshFromServer() async throws {
        try await refreshAccountData()
    }

    /// Background event sync: pull the latest events into the store.
    func syncEventsInBackground() async {
        await Self.performEventSync(eventRepository: eventRepository)
    }

    /// Background reminder refresh: reschedule reminders for saved and RSVP'd
    /// events and refresh the daily summary.
    func rescheduleRemindersInBackground() async {
        await Self.performReminderRefresh(
            eventRepository: eventRepository,
            savedEventRepository: savedEventRepository,
            reminderRepository: reminderRepository
        )
    }

    // Shared implementations so the background closures and the instance methods
    // stay in lockstep without capturing `self` during init.
    private static func performEventSync(eventRepository: any EventRepository) async {
        try? await eventRepository.refreshEvents()
    }

    private static func performReminderRefresh(
        eventRepository: any EventRepository,
        savedEventRepository: any SavedEventRepository,
        reminderRepository: any ReminderRepository
    ) async {
        let saved = (try? savedEventRepository.savedEvents()) ?? []
        let rsvped = ((try? eventRepository.upcomingEvents()) ?? []).filter(\.isRsvped)
        var seen = Set<String>()
        for event in saved + rsvped where seen.insert(event.id).inserted {
            await reminderRepository.scheduleReminder(for: event)
        }
        await reminderRepository.refreshDailySummary()
    }

    /// True when the process is hosting a unit-test run.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// The environment the host app should launch with: the live on-disk store
    /// normally, or a throwaway in-memory one while unit tests are hosting.
    static func bootstrapEnvironment() -> AppEnvironment {
        isRunningTests ? preview() : .live()
    }

    /// Production assembly: on-disk store, tokens in the Keychain.
    static func live() -> AppEnvironment {
        AppEnvironment(
            modelContainer: ModelContainerFactory.makePersistent(),
            authSession: AuthSession(store: KeychainTokenStore())
        )
    }

    /// Previews: an in-memory store, "logged in" so they show the app rather
    /// than the login screen. Phase 9A: there's no bundled demo data any more,
    /// so lists start empty and network calls fail (no server in a preview).
    static func preview() -> AppEnvironment {
        AppEnvironment(
            modelContainer: ModelContainerFactory.makeInMemory(),
            authSession: AuthSession(store: InMemoryTokenStore(AuthTokens(accessToken: "preview", refreshToken: "preview")))
        )
    }
}
