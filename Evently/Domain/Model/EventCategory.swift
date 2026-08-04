//
//  EventCategory.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The categories an event can belong to.
///
/// `displayName` and `iconSystemName` live here (as plain strings) so the domain
/// stays UI-framework-free while still driving consistent labels and SF Symbols
/// across the app.
enum EventCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case technology
    case business
    case design
    case sports
    case education
    case music
    case community
    case health

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .technology: return "Technology"
        case .business: return "Business"
        case .design: return "Design"
        case .sports: return "Sports"
        case .education: return "Education"
        case .music: return "Music"
        case .community: return "Community"
        case .health: return "Health"
        }
    }

    var iconSystemName: String {
        switch self {
        case .technology: return "cpu"
        case .business: return "briefcase"
        case .design: return "paintbrush.pointed"
        case .sports: return "figure.run"
        case .education: return "graduationcap"
        case .music: return "music.note"
        case .community: return "person.3"
        case .health: return "heart.text.square"
        }
    }
}
