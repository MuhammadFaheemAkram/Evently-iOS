//
//  TicketUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// All of the user's booked tickets from the offline store.
@MainActor
struct ObserveTicketsUseCase {
    let repository: any TicketRepository
    func callAsFunction() throws -> [Ticket] {
        try repository.tickets()
    }
}

/// A single ticket by id.
@MainActor
struct GetTicketDetailUseCase {
    let repository: any TicketRepository
    func callAsFunction(id: String) throws -> Ticket? {
        try repository.ticket(id: id)
    }
}
