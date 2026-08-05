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
    let demoDataRepository: any DemoDataRepository

    private let seeder: DemoDataSeeder
    private var didBootstrap = false

    init(
        modelContainer: ModelContainer,
        router: Router = Router(),
        clock: any Clock = SystemClock(),
        settings: SettingsStore = SettingsStore(),
        eventService: any EventService = FakeEventService(),
        organizerService: any OrganizerService = FakeOrganizerService(),
        scheduleService: any ScheduleService = FakeScheduleService()
    ) {
        self.router = router
        self.clock = clock
        self.modelContainer = modelContainer
        self.settings = settings

        // All stores share the container's main context (main-actor bound).
        let context = modelContainer.mainContext
        let eventStore = EventStore(context: context)
        let ticketStore = TicketStore(context: context)
        let scheduleStore = ScheduleStore(context: context)
        let recentSearchStore = RecentSearchStore(context: context)
        let profileStore = ProfileStore(context: context)
        let maintenanceStore = MaintenanceStore(context: context)

        let seeder = DemoDataSeeder(
            eventStore: eventStore,
            scheduleStore: scheduleStore,
            profileStore: profileStore
        )
        self.seeder = seeder

        self.eventRepository = EventRepositoryLive(service: eventService, store: eventStore)
        self.savedEventRepository = SavedEventRepositoryLive(store: eventStore)
        self.searchRepository = SearchRepositoryLive(
            service: eventService,
            store: eventStore,
            recentSearchStore: recentSearchStore,
            clock: clock
        )
        self.rsvpRepository = RsvpRepositoryLive(
            service: eventService,
            eventStore: eventStore,
            ticketStore: ticketStore
        )
        self.ticketRepository = TicketRepositoryLive(store: ticketStore)
        self.scheduleRepository = ScheduleRepositoryLive(service: scheduleService, store: scheduleStore)
        self.organizerRepository = OrganizerRepositoryLive(service: organizerService, store: eventStore)
        self.profileRepository = ProfileRepositoryLive(store: profileStore)
        self.settingsRepository = SettingsRepositoryLive(store: settings)
        self.demoDataRepository = DemoDataRepositoryLive(maintenanceStore: maintenanceStore, seeder: seeder)
    }

    /// True when the process is hosting a unit-test run.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// The environment the host app should launch with: the live on-disk store
    /// normally, or a throwaway in-memory one while unit tests are hosting.
    static func bootstrapEnvironment() -> AppEnvironment {
        isRunningTests
            ? AppEnvironment(modelContainer: ModelContainerFactory.makeInMemory())
            : .live()
    }

    /// Production assembly: on-disk store.
    static func live() -> AppEnvironment {
        AppEnvironment(modelContainer: ModelContainerFactory.makePersistent())
    }

    /// Preview/test assembly: in-memory store, pre-seeded with demo data.
    static func preview() -> AppEnvironment {
        let environment = AppEnvironment(modelContainer: ModelContainerFactory.makeInMemory())
        try? environment.seeder.seedIfNeeded()
        return environment
    }

    /// One-time app startup work: seed demo data if the store is empty. Safe to
    /// call more than once.
    func bootstrap() async {
        guard !didBootstrap else { return }
        didBootstrap = true
        do {
            try seeder.seedIfNeeded()
        } catch {
            // Non-fatal: features surface their own error states; the app still runs.
            print("Evently: demo data seeding failed — \(error)")
        }
    }
}
