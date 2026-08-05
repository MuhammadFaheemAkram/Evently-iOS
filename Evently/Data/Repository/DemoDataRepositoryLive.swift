//
//  DemoDataRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `DemoDataRepository` coordinating the maintenance store and the seeder.
@MainActor
final class DemoDataRepositoryLive: DemoDataRepository {
    private let maintenanceStore: MaintenanceStore
    private let seeder: DemoDataSeeder

    init(maintenanceStore: MaintenanceStore, seeder: DemoDataSeeder) {
        self.maintenanceStore = maintenanceStore
        self.seeder = seeder
    }

    func clearCache() throws {
        try maintenanceStore.clearCache()
    }

    func resetDemoData() throws {
        try maintenanceStore.deleteAll()
        try seeder.seedIfNeeded()   // store is now empty, so this re-seeds
    }
}
