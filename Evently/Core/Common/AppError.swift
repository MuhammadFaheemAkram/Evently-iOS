//
//  AppError.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// A small, presentable error type used across the app.
///
/// Features surface `AppError` in their error state so views can show a
/// consistent message and (optionally) a retry action, instead of leaking raw
/// `Error` values from the network or persistence layers into the UI.
enum AppError: Error, Equatable, LocalizedError, Sendable {
    /// The device (or fake service) could not reach data.
    case offline
    /// A request failed for a generic/unknown reason.
    case network
    /// The requested resource could not be found.
    case notFound
    /// User input failed validation, with a human-readable reason.
    case validation(String)
    /// A catch-all with a message for anything not otherwise categorised.
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You appear to be offline. Showing saved data where available."
        case .network:
            return "Something went wrong while loading. Please try again."
        case .notFound:
            return "We couldn't find what you were looking for."
        case let .validation(message):
            return message
        case let .unknown(message):
            return message
        }
    }
}
