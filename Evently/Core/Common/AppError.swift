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
    /// Phase 9A: the JSON didn't match the app's DTOs.
    case decoding
    /// Phase 9A: the API said no; `message` is its own sentence
    /// ("This event is sold out."), `code` its machine code (SOLD_OUT).
    case server(message: String, code: String, statusCode: Int)
    /// Phase 9A: the refresh token was refused: the user must log in again.
    case sessionExpired

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You appear to be offline. Showing saved data where available."
        case .network:
            return "We couldn't reach the Evently server. Check your connection and try again."
        case .notFound:
            return "We couldn't find what you were looking for."
        case let .validation(message):
            return message
        case let .unknown(message):
            return message
        case .decoding:
            return "The server sent something this version of Evently can't read."
        case let .server(message, _, _):
            return message
        case .sessionExpired:
            return "Your session has ended. Please log in again."
        }
    }
}
