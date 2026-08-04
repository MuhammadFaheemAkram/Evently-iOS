//
//  BundledJSONLoader.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Used only to resolve the bundle that actually contains the seed resources.
/// `Bundle(for:)` on this type works both in the running app and in hosted
/// tests, avoiding `Bundle.main` ambiguity.
private final class BundleToken {}

/// Decodes bundled JSON resources into `Codable` DTOs.
///
/// Centralising decoding (and the ISO-8601 date strategy) keeps every fake
/// service and the demo seeder consistent, and makes the JSON→DTO step trivial
/// to reuse and test.
struct BundledJSONLoader: Sendable {
    let bundle: Bundle

    init(bundle: Bundle = Bundle(for: BundleToken.self)) {
        self.bundle = bundle
    }

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    /// Decode `<resource>.json` from the bundle into `[T]`.
    func loadArray<T: Decodable>(_ resource: String, as type: T.Type = T.self) throws -> [T] {
        let data = try loadData(resource)
        return try Self.decoder.decode([T].self, from: data)
    }

    private func loadData(_ resource: String) throws -> Data {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw AppError.notFound
        }
        return try Data(contentsOf: url)
    }
}
