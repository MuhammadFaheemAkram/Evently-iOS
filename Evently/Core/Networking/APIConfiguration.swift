//
//  APIConfiguration.swift
//  Evently
//
//  Created by BitFuse on 25/11/2026.
//

import Foundation

/// Where the Evently API lives (the FastAPI project in
/// `~/BitFuse/Python/evently-api`, port 8002).
///
/// The Simulator shares the Mac's network, so `127.0.0.1` IS the Mac (the
/// Android emulator needs `10.0.2.2` instead). For an iPhone on the same
/// Wi-Fi, set `EVENTLY_API_BASE_URL` in the scheme's environment variables,
/// e.g. `http://192.168.1.20:8002/api/v1/`.
nonisolated enum APIConfiguration {
    static let defaultBaseURL = URL(string: "http://127.0.0.1:8002/api/v1/")!

    static var baseURL: URL {
        if let override = ProcessInfo.processInfo.environment["EVENTLY_API_BASE_URL"],
           let url = URL(string: override) {
            return url
        }
        return defaultBaseURL
    }
}
