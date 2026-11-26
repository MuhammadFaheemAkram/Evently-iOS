# Data Model

Evently keeps **four representations** of each concept, connected by mappers, so each layer can change independently.

| Layer | Type suffix | Example | Purpose |
|---|---|---|---|
| Wire (network) | `…DTO` | `EventSummaryDTO`, `EventDetailDTO`, `TicketDTO` | The Evently API's JSON (Phase 9A); money as strings, enums as strings with fallbacks. |
| Persistence | `…Entity` | `EventEntity` | SwiftData `@Model`; the offline source of truth. |
| Domain | *(none)* | `Event` | Plain `Sendable` value type used by features. |
| UI | *(view models)* | `TicketItem` | Only where a screen needs a derived shape. |

Mappers (in `Data/Mapper/`) translate DTO ↔ entity ↔ domain and **preserve per-user flags** (`isSaved`, `isRsvped`, `isBookmarked`) across API refreshes.

## SwiftData entities

All entities live in `Core/Persistence/Entity/` and are registered in `ModelContainerFactory.schema`.

| Entity | Key fields | Notes |
|---|---|---|
| `EventEntity` | `id` (unique), title, `categoryRaw`, `priceTypeRaw`, start/end, location, `isFeatured`, `isSaved`, `isRsvped` | Related to `OrganizerEntity`. Enum values stored as raw strings for predicate-friendliness. |
| `OrganizerEntity` | `id` (unique), name, bio, avatarURL, totalEvents | `@Relationship(inverse: \EventEntity.organizer) events` |
| `TicketEntity` | `id` (unique), eventId, userName, `ticketTypeRaw`, qrCodeText, createdAt | Created on RSVP. |
| `ScheduleSessionEntity` | `id` (unique), eventId, title, speakerName, start/end, `isBookmarked` | |
| `RecentSearchEntity` | `query` (unique), createdAt | Re-searching bumps the timestamp. |
| `UserProfileEntity` | `id` (unique), name, email, avatarURL | Single demo profile. |

### Relationship

```
OrganizerEntity 1 ──< EventEntity        (inverse defined on OrganizerEntity.events)
```

The inverse is declared on exactly one side. A demo reset deletes events and organizers **per-instance** (a bulk `delete(model:)` on the related types can fail to tear the relationship down).

## Domain models

Defined in `Domain/Model/`, all `Sendable` value types:

- `Event`, `Organizer`, `Ticket`, `ScheduleSession`, `UserProfile`
- `EventLocation` (value object)
- Enums: `EventCategory`, `PriceType`, `TicketType`
- Settings: `AppSettings`, `AppTheme`, `ReminderLeadTime`
- Search: `EventFilters` (with a pure `matches(_:now:)` predicate), `DateRangeFilter`, `RsvpStatusFilter`

## Stores

Thin `@MainActor` CRUD wrappers over the container's `mainContext` (in `Core/Persistence/Store/`): `EventStore`, `TicketStore`, `ScheduleStore`, `RecentSearchStore`, `ProfileStore`, `MaintenanceStore`. Stores return **entities**; repositories map them to **domain** models.

## Where the data comes from (Phase 9A)

The bundled JSON and `DemoDataSeeder` are gone (they remain on `main`). After login the app downloads from the Evently API into SwiftData. New in 9A, all with defaults so an existing store migrates by itself:

| Entity | New fields |
|---|---|
| `EventEntity` | `seatsLeft`, `address`, `ticketOptions: [TicketOption]` (a Codable composite attribute), `hasDetails` |
| `TicketEntity` | `statusRaw`, `eventTitle`, `eventStart`, `eventEnd`, `eventIsOnline`, `eventVenue`, `eventCity`, `isEventCancelled` |

The store is wiped at logout and at every login.

**Phase 9B:**
- No new entities.
- Live seat counts are written into the existing `EventEntity` fields (`seatsLeft`, `attendeeCount`, each `ticketOptions[i].seatsLeft`).
- Notifications are not cached.
- The account settings (notifications, reminder time, city) are the server's, copied into `SettingsStore` (`UserDefaults`) and removed at login and logout; the theme stays.
- `ReminderLeadTime` is now 5, 15, 30, 60, 120 or 1440 minutes; an old stored `0` falls back to 1 hour.

## Persistence choices

- Enum fields are persisted as **raw strings** (`categoryRaw`, `priceTypeRaw`, `ticketTypeRaw`) for predicate compatibility; mappers decode defensively (unknown values fall back to a safe default).
- `URL?` and `Date` are stored natively.
- The in-memory configuration (`isStoredInMemoryOnly: true`) is used for previews and tests.
