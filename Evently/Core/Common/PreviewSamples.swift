//
//  PreviewSamples.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

#if DEBUG
import Foundation

/// Sample domain values for SwiftUI previews only (compiled out of release
/// builds). Tests use the seeded in-memory store instead.
enum PreviewSamples {
    static let organizer = Organizer(
        id: "org-1",
        name: "TechForward",
        bio: "TechForward runs practical conferences and workshops for engineers, from mobile to machine learning.",
        avatarURL: URL(string: "https://i.pravatar.cc/200?u=org-1"),
        totalEvents: 4
    )

    static let event = Event(
        id: "evt-1",
        title: "iOS Dev Summit 2026",
        description: "A full day of deep-dive talks on SwiftUI, Swift concurrency, and shipping delightful apps.",
        category: .technology,
        organizer: organizer,
        startTime: Date(timeIntervalSince1970: 1_787_500_800),
        endTime: Date(timeIntervalSince1970: 1_787_533_200),
        location: EventLocation(isOnline: false, venue: "Moscone Center", city: "San Francisco"),
        bannerURL: URL(string: "https://picsum.photos/seed/evt-1/800/450"),
        attendeeCount: 1240,
        isSaved: false,
        isRsvped: false,
        priceType: .paid
    )

    static let onlineEvent = Event(
        id: "evt-2",
        title: "Startup Growth Masterclass",
        description: "Founders share the playbooks behind sustainable growth.",
        category: .business,
        organizer: organizer,
        startTime: Date(timeIntervalSince1970: 1_788_710_400),
        endTime: Date(timeIntervalSince1970: 1_788_721_200),
        location: EventLocation(isOnline: true),
        bannerURL: nil,
        attendeeCount: 860,
        isSaved: true,
        isRsvped: false,
        priceType: .free
    )

    static let session = ScheduleSession(
        id: "sess-1-1",
        eventId: "evt-1",
        title: "Opening Keynote: The State of SwiftUI",
        speakerName: "Ana Ruiz",
        startTime: Date(timeIntervalSince1970: 1_787_500_800),
        endTime: Date(timeIntervalSince1970: 1_787_504_400),
        isBookmarked: false
    )
}
#endif
